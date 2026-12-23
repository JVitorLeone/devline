<#
.SYNOPSIS
  Decides which review rules apply to a list of changed files.

.DESCRIPTION
  Reads the .md files in the rule folders (simple YAML front matter), skips rules with
  status deprecated and returns JSON with:
    applicable     rules with a glob that matches at least one file. "files" has the matching files that
                   may be read; "nameOnly" has the forbidden ones, to be judged by their name only
    prLevel        rules without a glob (evaluated over the whole PR, always inline)
    notApplicable  ids of rules with a glob that matched no file
    dynamic        rules with check: dynamic or both (UI rules checked on the rendered screen)
    forbidden      changed files that match a glob in -ExcludeList
    invalid        { path, reason } of the rules left out: no valid front matter (no id) or a malformed glob

  -FileList is a UTF-8 file with one plain path per line, as written by:
    git -c core.quotepath=false diff --name-only --diff-filter=d --output=files.txt <base> <head>
  A path quoted by git or a name-status line stops the script: it would match no rule and go unnoticed.

  -ExcludeList is a UTF-8 file with one glob per line (the never_read list of the profile). A malformed
  glob there stops the script.

  When the same id exists in more than one folder, the folder listed LAST wins
  (pass the base-rules folder first and the repository folders after it).

  Works on Windows PowerShell 5.1 and PowerShell 7. ASCII-only on purpose.

.EXAMPLE
  powershell -NoProfile -ExecutionPolicy Bypass -File filter-rules.ps1 -RulesDir docs/code-review/rules -FileList files.txt -ExcludeList never-read.txt
#>
param(
    [Parameter(Mandatory = $true)][string[]]$RulesDir,
    [string]$FileList,
    [string[]]$Files,
    [string]$ExcludeList,
    [string]$Out
)

$ErrorActionPreference = 'Stop'
$utf8 = New-Object System.Text.UTF8Encoding($false)

function ConvertTo-GlobRegex([string]$glob) {
    $g = $glob.Trim().Replace('\', '/')
    if ($g.StartsWith('./')) { $g = $g.Substring(2) }
    if ($g.StartsWith('/')) { $g = $g.Substring(1) }
    $isFolder = $g.EndsWith('/')
    $g = $g.TrimEnd('/')
    if (-not $g.Contains('/')) { $g = '**/' + $g }
    if ($isFolder) { $g += '/**' }
    $sb = New-Object System.Text.StringBuilder
    $i = 0
    $inBraces = $false
    while ($i -lt $g.Length) {
        $c = $g[$i]
        if ($c -eq '*') {
            if (($i + 1) -lt $g.Length -and $g[$i + 1] -eq '*') {
                if (($i + 2) -lt $g.Length -and $g[$i + 2] -eq '/') {
                    [void]$sb.Append('(?:.*/)?'); $i += 3; continue
                }
                [void]$sb.Append('.*'); $i += 2; continue
            }
            [void]$sb.Append('[^/]*'); $i++; continue
        }
        if ($c -eq '?') { [void]$sb.Append('[^/]'); $i++; continue }
        if ($c -eq '{') { [void]$sb.Append('(?:'); $inBraces = $true; $i++; continue }
        if ($c -eq '}' -and $inBraces) { [void]$sb.Append(')'); $inBraces = $false; $i++; continue }
        if ($c -eq ',' -and $inBraces) { [void]$sb.Append('|'); $i++; continue }
        [void]$sb.Append([regex]::Escape([string]$c))
        $i++
    }
    if ($inBraces) { throw "unclosed '{' in glob: $glob" }
    $opt = [System.Text.RegularExpressions.RegexOptions]::IgnoreCase
    try { return New-Object System.Text.RegularExpressions.Regex(('^' + $sb.ToString() + '$'), $opt) }
    catch { throw "malformed glob: $glob" }
}

function Test-AnyMatch($regexes, [string]$path) {
    foreach ($rx in $regexes) { if ($rx.IsMatch($path)) { return $true } }
    return $false
}

function Get-ScalarValue([string]$v) {
    $v = $v.Trim()
    if ($v.Length -ge 2 -and (($v.StartsWith('"') -and $v.EndsWith('"')) -or ($v.StartsWith("'") -and $v.EndsWith("'")))) {
        $v = $v.Substring(1, $v.Length - 2)
    }
    return $v
}

function Get-InlineList([string]$v) {
    $v = $v.Trim()
    if ($v -eq '' -or $v -eq '[]' -or $v -eq '~' -or $v -eq 'null') { return @() }
    if ($v.StartsWith('[') -and $v.EndsWith(']')) {
        $inner = $v.Substring(1, $v.Length - 2)
        $items = @()
        foreach ($m in [regex]::Matches($inner, '"([^"]*)"|''([^'']*)''|([^,\s][^,]*)')) {
            if ($m.Groups[1].Success) { $items += $m.Groups[1].Value }
            elseif ($m.Groups[2].Success) { $items += $m.Groups[2].Value }
            else { $t = $m.Groups[3].Value.Trim(); if ($t -ne '') { $items += $t } }
        }
        return $items
    }
    return @(Get-ScalarValue $v)
}

function Read-FrontMatter([string]$path) {
    $text = [System.IO.File]::ReadAllText($path, $utf8)
    $text = $text.TrimStart([char]0xFEFF)
    $lines = $text -split "`r?`n"
    if ($lines.Count -lt 2 -or $lines[0].Trim() -ne '---') { return $null }
    $fm = @{}
    $listKey = $null
    for ($k = 1; $k -lt $lines.Count; $k++) {
        $l = $lines[$k]
        if ($l.Trim() -eq '---') { break }
        if ($listKey -and $l -match '^\s+-\s+(.*)$') {
            $fm[$listKey] = @($fm[$listKey]) + @(Get-ScalarValue $matches[1])
            continue
        }
        $listKey = $null
        if ($l -match '^([A-Za-z_][A-Za-z0-9_\-]*)\s*:\s*(.*)$') {
            $key = $matches[1]
            $noComment = ($matches[2] -replace '\s+#.*$', '')
            if ($noComment.Trim() -eq '') {
                $fm[$key] = @()
                $listKey = $key
            }
            elseif ($key -eq 'glob') {
                $fm[$key] = @(Get-InlineList $noComment)
            }
            else {
                $fm[$key] = Get-ScalarValue $noComment
            }
        }
    }
    return $fm
}

# ---- changed files
$list = @()
if ($FileList) {
    $list += [System.IO.File]::ReadAllLines((Resolve-Path $FileList).Path, $utf8)
}
# With "powershell -File", a list "a","b" arrives as a single string "a,b": split on commas.
if ($Files) { foreach ($a in $Files) { $list += ($a -split ',') } }
for ($k = 0; $k -lt $list.Count; $k++) {
    if ($list[$k].Contains("`t")) { throw "File list, line $($k + 1): name-status line. Use --name-only, one path per line." }
    if ($list[$k].StartsWith('"')) { throw "File list, line $($k + 1): path quoted by git. Use: git -c core.quotepath=false diff --name-only --output=<file> ..." }
}
$list = @($list | ForEach-Object { $_.Trim().Replace('\', '/').TrimStart('/') } | Where-Object { $_ -ne '' } | Select-Object -Unique)

# ---- forbidden files
$forbidden = @()
if ($ExcludeList) {
    $exclude = @([System.IO.File]::ReadAllLines((Resolve-Path $ExcludeList).Path, $utf8) | Where-Object { $_.Trim() -ne '' } | ForEach-Object {
            if ($_.Trim() -match '^["'']') { throw "ExcludeList: one glob per line, without quotes: $_" }
            try { ConvertTo-GlobRegex $_ } catch { throw "ExcludeList: $($_.Exception.Message)" }
        })
    $forbidden = @($list | Where-Object { Test-AnyMatch $exclude $_ })
}

# ---- rules (last folder wins on repeated id)
$byId = [ordered]@{}
$invalid = @()
# Same "powershell -File" behavior: several folders may arrive as one comma-separated string.
$dirs = @()
foreach ($d in $RulesDir) { $dirs += @($d -split ',' | ForEach-Object { $_.Trim() } | Where-Object { $_ -ne '' }) }
foreach ($dir in $dirs) {
    if (-not (Test-Path $dir)) { throw "Rules folder not found: $dir" }
    foreach ($file in (Get-ChildItem -Path $dir -Filter *.md -File | Sort-Object Name)) {
        if ($file.Name.StartsWith('_')) { continue }
        $fm = Read-FrontMatter $file.FullName
        if ($null -eq $fm -or -not $fm.ContainsKey('id') -or [string]::IsNullOrWhiteSpace([string]$fm['id'])) {
            $invalid += [pscustomobject]@{ path = $file.FullName; reason = 'no front matter with an id' }
            continue
        }
        $status = if ($fm.ContainsKey('status')) { [string]$fm['status'] } else { 'active' }
        if ($status -eq 'deprecated') {
            if ($byId.Contains($fm['id'])) { $byId.Remove($fm['id']) }
            continue
        }
        $globs = @()
        if ($fm.ContainsKey('glob')) { $globs = @($fm['glob'] | Where-Object { $_ -and ([string]$_).Trim() -ne '' }) }
        $byId[[string]$fm['id']] = [pscustomobject]@{
            id         = [string]$fm['id']
            title      = [string]$fm['title']
            severity   = if ($fm.ContainsKey('severity')) { [string]$fm['severity'] } else { 'warning' }
            category   = if ($fm.ContainsKey('category')) { [string]$fm['category'] } else { 'other' }
            evaluation = if ($fm.ContainsKey('evaluation')) { [string]$fm['evaluation'] } else { 'batch' }
            check      = if ($fm.ContainsKey('check')) { [string]$fm['check'] } else { $null }
            glob       = $globs
            path       = $file.FullName
        }
    }
}

$applicable = @()
$prLevel = @()
$notApplicable = @()
foreach ($r in $byId.Values) {
    if ($r.glob.Count -eq 0) {
        # A rule checked only on the rendered screen cannot be evaluated on a diff: it is listed in "dynamic" only.
        if ($r.check -eq 'dynamic') { continue }
        $prLevel += [pscustomobject]@{ id = $r.id; title = $r.title; severity = $r.severity; category = $r.category; evaluation = 'inline'; check = $r.check; path = $r.path }
        continue
    }
    try { $regexes = @($r.glob | ForEach-Object { ConvertTo-GlobRegex $_ }) }
    catch {
        $invalid += [pscustomobject]@{ path = $r.path; reason = $_.Exception.Message }
        continue
    }
    $hits = @($list | Where-Object { Test-AnyMatch $regexes $_ })
    if ($hits.Count -gt 0) {
        $applicable += [pscustomobject]@{ id = $r.id; title = $r.title; severity = $r.severity; category = $r.category; evaluation = $r.evaluation; check = $r.check; path = $r.path; files = @($hits | Where-Object { $forbidden -notcontains $_ }); nameOnly = @($hits | Where-Object { $forbidden -contains $_ }) }
    }
    else {
        $notApplicable += $r.id
    }
}

# Rules checked on the rendered screen (check: dynamic | both), whatever their glob.
$dynamic = @($byId.Values | Where-Object { $_.check -eq 'dynamic' -or $_.check -eq 'both' } | ForEach-Object { [pscustomobject]@{ id = $_.id; title = $_.title; severity = $_.severity; category = $_.category; check = $_.check; path = $_.path } })

$result = [pscustomobject]@{
    totalRules    = $byId.Count
    totalFiles    = $list.Count
    applicable    = $applicable
    prLevel       = $prLevel
    notApplicable = $notApplicable
    dynamic       = $dynamic
    forbidden     = $forbidden
    invalid       = $invalid
}
$json = $result | ConvertTo-Json -Depth 8
if ($Out) {
    [System.IO.File]::WriteAllText($Out, $json, $utf8)
    Write-Output "ok: $Out"
}
else {
    [Console]::OutputEncoding = $utf8
    Write-Output $json
}
