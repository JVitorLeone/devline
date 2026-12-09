<#
.SYNOPSIS
  Decides which review rules apply to a list of changed files.

.DESCRIPTION
  Reads the .md files in the rule folders (simple YAML front matter), skips rules with
  status deprecated and returns JSON with:
    applicable     rules with a glob that matches at least one file (with the matching files)
    prLevel        rules without a glob (evaluated over the whole PR, always inline)
    notApplicable  ids of rules with a glob that matched no file
    dynamic        rules with check: dynamic or both (UI rules checked on the rendered screen)
    invalid        .md files without valid front matter (no id)

  When the same id exists in more than one folder, the folder listed LAST wins
  (pass the base-rules folder first and the repository folders after it).

  Works on Windows PowerShell 5.1 and PowerShell 7. ASCII-only on purpose.

.EXAMPLE
  powershell -NoProfile -ExecutionPolicy Bypass -File filter-rules.ps1 -RulesDir docs/code-review/rules -FileList files.txt
#>
param(
    [Parameter(Mandatory = $true)][string[]]$RulesDir,
    [string]$FileList,
    [string[]]$Files,
    [string]$Out
)

$ErrorActionPreference = 'Stop'
$utf8 = New-Object System.Text.UTF8Encoding($false)

function ConvertTo-GlobRegex([string]$glob) {
    $g = $glob.Trim().Replace('\', '/')
    if ($g.StartsWith('./')) { $g = $g.Substring(2) }
    if ($g.StartsWith('/')) { $g = $g.Substring(1) }
    if (-not $g.Contains('/')) { $g = '**/' + $g }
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
    return '^' + $sb.ToString() + '$'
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
$list = @($list | ForEach-Object { $_.Trim().Replace('\', '/').TrimStart('/') } | Where-Object { $_ -ne '' } | Select-Object -Unique)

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
            $invalid += $file.FullName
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
$opt = [System.Text.RegularExpressions.RegexOptions]::IgnoreCase
foreach ($r in $byId.Values) {
    if ($r.glob.Count -eq 0) {
        # A rule checked only on the rendered screen cannot be evaluated on a diff: it is listed in "dynamic" only.
        if ($r.check -eq 'dynamic') { continue }
        $prLevel += [pscustomobject]@{ id = $r.id; title = $r.title; severity = $r.severity; category = $r.category; evaluation = 'inline'; check = $r.check; path = $r.path }
        continue
    }
    $regexes = @($r.glob | ForEach-Object { New-Object System.Text.RegularExpressions.Regex((ConvertTo-GlobRegex $_), $opt) })
    $hits = @()
    foreach ($f in $list) {
        foreach ($rx in $regexes) { if ($rx.IsMatch($f)) { $hits += $f; break } }
    }
    if ($hits.Count -gt 0) {
        $applicable += [pscustomobject]@{ id = $r.id; title = $r.title; severity = $r.severity; category = $r.category; evaluation = $r.evaluation; check = $r.check; path = $r.path; files = $hits }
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
