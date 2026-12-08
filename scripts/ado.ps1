<#
.SYNOPSIS
  Minimal Azure DevOps REST adapter for the devline skills.

.DESCRIPTION
  One action per call; output is always JSON (stdout in UTF-8, or -Out <file>).

  Read actions  : url, me, pr, threads, active-prs, workitem
  Write actions : thread-new, thread-reply, thread-status, pr-create, pr-update

  Built-in safety:
  - The PAT comes from an environment variable (name in -PatVar). The User-level value is read
    first (the process value can be stale after a setx), then the process value. The value is
    never printed.
  - Texts (comments, description, title) are read from UTF-8 files (-ContentFile, -TitleFile)
    and sent as UTF-8 bytes. This script is ASCII-only on purpose: Windows PowerShell 5.1 reads a
    script without BOM as ANSI and would mangle any accented literal.
  - thread-new with -AvoidDuplicate and thread-reply with -ExpectedComments check the current
    state by GET before writing.
  - pr-create and pr-update refuse a description longer than -DescriptionLimit (default 4000).

  Works on Windows PowerShell 5.1 and PowerShell 7.

.EXAMPLE
  powershell -NoProfile -ExecutionPolicy Bypass -File ado.ps1 -Action pr -Pr 10956
.EXAMPLE
  powershell -NoProfile -ExecutionPolicy Bypass -File ado.ps1 -Action thread-new -Pr 10956 -Path src/a.cs -Line 42 -ContentFile finding1.md -AvoidDuplicate
#>
param(
    [Parameter(Mandatory = $true)]
    [ValidateSet('url', 'me', 'pr', 'threads', 'active-prs', 'workitem', 'thread-new', 'thread-reply', 'thread-status', 'pr-create', 'pr-update')]
    [string]$Action,
    [string]$RemoteUrl,
    [int]$Pr,
    [int]$Thread,
    [int]$Id,
    [string]$ContentFile,
    [string]$Path,
    [int]$Line,
    [int]$EndLine,
    [ValidateSet('', 'active', 'pending', 'fixed', 'wontFix', 'closed', 'byDesign')]
    [string]$Status = '',
    [string]$Source,
    [string]$Target,
    [string]$TitleFile,
    [string]$WorkItems,
    [switch]$Draft,
    [switch]$AvoidDuplicate,
    [int]$ExpectedComments = -1,
    [switch]$IncludeSystem,
    [int]$DescriptionLimit = 4000,
    [string]$PatVar = 'ADO_PAT',
    [string]$Out
)

$ErrorActionPreference = 'Stop'
$utf8 = New-Object System.Text.UTF8Encoding($false)
[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
[Net.ServicePointManager]::Expect100Continue = $false
$apiVersion = 'api-version=7.1'

function Write-Result($obj) {
    $json = $obj | ConvertTo-Json -Depth 12
    if ($Out) {
        [System.IO.File]::WriteAllText($Out, $json, $utf8)
        Write-Output "ok: $Out"
    }
    else {
        [Console]::OutputEncoding = $utf8
        Write-Output $json
    }
}

function Get-Remote {
    if ($RemoteUrl) { return $RemoteUrl.Trim() }
    $r = (& git remote get-url origin 2>$null)
    if (-not $r) { throw 'No -RemoteUrl and no "git remote get-url origin" in the current folder.' }
    return ([string]$r).Trim()
}

function Get-AdoInfo([string]$remote) {
    $org = $null; $proj = $null; $repo = $null
    if ($remote -match '^https?://(?:[^@/]+@)?dev\.azure\.com/([^/]+)/([^/]+)/_git/([^/?#]+)') {
        $org = $matches[1]; $proj = $matches[2]; $repo = $matches[3]
    }
    elseif ($remote -match '^https?://(?:[^@/]+@)?([^./]+)\.visualstudio\.com/(?:DefaultCollection/)?([^/]+)/_git/([^/?#]+)') {
        $org = $matches[1]; $proj = $matches[2]; $repo = $matches[3]
    }
    elseif ($remote -match '^(?:ssh://)?[^@]+@(?:ssh\.dev\.azure\.com|vs-ssh\.visualstudio\.com)[:/]v3/([^/]+)/([^/]+)/([^/?#]+)') {
        $org = $matches[1]; $proj = $matches[2]; $repo = $matches[3]
    }
    else {
        throw "Remote is not an Azure DevOps URL: $remote"
    }
    $repo = $repo -replace '\.git$', ''
    $org = [uri]::UnescapeDataString($org)
    $proj = [uri]::UnescapeDataString($proj)
    $repo = [uri]::UnescapeDataString($repo)
    $orgE = [uri]::EscapeDataString($org)
    $projE = [uri]::EscapeDataString($proj)
    $repoE = [uri]::EscapeDataString($repo)
    return [pscustomobject]@{
        organization = $org
        project      = $proj
        repository   = $repo
        orgBase      = "https://dev.azure.com/$orgE"
        projectApi   = "https://dev.azure.com/$orgE/$projE/_apis"
        repoApi      = "https://dev.azure.com/$orgE/$projE/_apis/git/repositories/$repoE"
        web          = "https://dev.azure.com/$orgE/$projE/_git/$repoE"
    }
}

function Get-Pat {
    $v = [Environment]::GetEnvironmentVariable($PatVar, 'User')
    if (-not $v) { $v = [Environment]::GetEnvironmentVariable($PatVar, 'Process') }
    if (-not $v) {
        throw "Environment variable $PatVar not found. Create a PAT (Code: Read & Write; Pull Request Threads: Read & Write; Work Items: Read) and run in your own terminal: setx $PatVar ""<your PAT>"""
    }
    return $v
}

function Invoke-Ado([string]$method, [string]$url, $body) {
    $pat = Get-Pat
    $auth = [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes(':' + $pat))
    $headers = @{ Authorization = "Basic $auth"; Accept = 'application/json' }
    $params = @{
        Method          = $method
        Uri             = $url
        Headers         = $headers
        TimeoutSec      = 60
        UseBasicParsing = $true
    }
    if ($null -ne $body) {
        $json = $body | ConvertTo-Json -Depth 12 -Compress
        $params.Body = $utf8.GetBytes($json)
        $params.ContentType = 'application/json; charset=utf-8'
    }
    try {
        $resp = Invoke-WebRequest @params
    }
    catch {
        $code = $null
        try { $code = [int]$_.Exception.Response.StatusCode } catch { }
        $detail = $_.ErrorDetails.Message
        if (-not $detail) { $detail = $_.Exception.Message }
        $hint = ''
        if ($code -eq 401) { $hint = ' (invalid or expired PAT)' }
        elseif ($code -eq 403) { $hint = ' (PAT lacks the scope this action needs)' }
        elseif ($code -eq 404) { $hint = ' (not found)' }
        if ($detail.Length -gt 600) { $detail = $detail.Substring(0, 600) }
        throw "HTTP $code$hint on $method $url :: $detail"
    }
    $ms = New-Object System.IO.MemoryStream
    $resp.RawContentStream.Position = 0
    $resp.RawContentStream.CopyTo($ms)
    $text = $utf8.GetString($ms.ToArray())
    if ([string]::IsNullOrWhiteSpace($text)) { return $null }
    return ($text | ConvertFrom-Json)
}

function Read-TextFile([string]$file, [string]$paramName) {
    if (-not $file) { throw "Provide -$paramName (UTF-8 file with the text)." }
    $t = [System.IO.File]::ReadAllText((Resolve-Path $file).Path, $utf8)
    return $t.TrimStart([char]0xFEFF)
}

function Get-FullRef([string]$b) {
    if ($b.StartsWith('refs/')) { return $b }
    return 'refs/heads/' + $b
}

function ConvertTo-ThreadSummary($t) {
    $ctx = $t.threadContext
    $file = $null; $ls = $null; $le = $null
    if ($ctx -and $ctx.filePath) {
        $file = $ctx.filePath
        if ($ctx.rightFileStart) { $ls = $ctx.rightFileStart.line }
        if ($ctx.rightFileEnd) { $le = $ctx.rightFileEnd.line }
    }
    $comments = @()
    foreach ($c in @($t.comments)) {
        if ($c.isDeleted) { continue }
        $comments += [pscustomobject]@{
            id       = $c.id
            parent   = $c.parentCommentId
            author   = $c.author.displayName
            authorId = $c.author.id
            date     = $c.publishedDate
            type     = $c.commentType
            text     = $c.content
        }
    }
    return [pscustomobject]@{
        id       = $t.id
        status   = $t.status
        file     = $file
        line     = $ls
        endLine  = $le
        created  = $t.publishedDate
        comments = $comments
    }
}

function Test-SystemThread($t) {
    $cs = @($t.comments | Where-Object { -not $_.isDeleted })
    if ($cs.Count -eq 0) { return $true }
    $human = @($cs | Where-Object { $_.commentType -ne 'system' })
    return ($human.Count -eq 0)
}

$info = $null
if ($Action -ne 'url') { $info = Get-AdoInfo (Get-Remote) }

switch ($Action) {
    'url' {
        Write-Result (Get-AdoInfo (Get-Remote))
    }
    'me' {
        $r = Invoke-Ado 'GET' "$($info.orgBase)/_apis/connectionData" $null
        Write-Result ([pscustomobject]@{ id = $r.authenticatedUser.id; name = $r.authenticatedUser.providerDisplayName })
    }
    'pr' {
        if (-not $Pr) { throw 'Provide -Pr.' }
        $p = Invoke-Ado 'GET' "$($info.repoApi)/pullrequests/$($Pr)?$apiVersion" $null
        $wi = $null
        try { $wi = Invoke-Ado 'GET' "$($info.repoApi)/pullrequests/$Pr/workitems?$apiVersion" $null } catch { }
        Write-Result ([pscustomobject]@{
                id           = $p.pullRequestId
                title        = $p.title
                status       = $p.status
                draft        = $p.isDraft
                author       = $p.createdBy.displayName
                authorId     = $p.createdBy.id
                created      = $p.creationDate
                source       = ($p.sourceRefName -replace '^refs/heads/', '')
                target       = ($p.targetRefName -replace '^refs/heads/', '')
                sourceCommit = $p.lastMergeSourceCommit.commitId
                targetCommit = $p.lastMergeTargetCommit.commitId
                mergeStatus  = $p.mergeStatus
                description  = $p.description
                reviewers    = @($p.reviewers | ForEach-Object { [pscustomobject]@{ name = $_.displayName; vote = $_.vote; required = $_.isRequired } })
                workItems    = @($wi.value | ForEach-Object { $_.id })
                url          = "$($info.web)/pullrequest/$($p.pullRequestId)"
            })
    }
    'threads' {
        if (-not $Pr) { throw 'Provide -Pr.' }
        $r = Invoke-Ado 'GET' "$($info.repoApi)/pullRequests/$Pr/threads?$apiVersion" $null
        $list = @()
        foreach ($t in @($r.value)) {
            if ($t.isDeleted) { continue }
            if (-not $IncludeSystem -and (Test-SystemThread $t)) { continue }
            $list += ConvertTo-ThreadSummary $t
        }
        Write-Result ([pscustomobject]@{ pr = $Pr; total = $list.Count; threads = $list })
    }
    'active-prs' {
        $url = "$($info.repoApi)/pullrequests?searchCriteria.status=active&`$top=200&$apiVersion"
        if ($Target) { $url += '&searchCriteria.targetRefName=' + [uri]::EscapeDataString((Get-FullRef $Target)) }
        $r = Invoke-Ado 'GET' $url $null
        Write-Result @($r.value | ForEach-Object {
                [pscustomobject]@{
                    id     = $_.pullRequestId
                    title  = $_.title
                    author = $_.createdBy.displayName
                    source = ($_.sourceRefName -replace '^refs/heads/', '')
                    target = ($_.targetRefName -replace '^refs/heads/', '')
                    url    = "$($info.web)/pullrequest/$($_.pullRequestId)"
                }
            })
    }
    'workitem' {
        if (-not $Id) { throw 'Provide -Id.' }
        $w = Invoke-Ado 'GET' "$($info.projectApi)/wit/workitems/$($Id)?`$expand=all&$apiVersion" $null
        $f = $w.fields
        Write-Result ([pscustomobject]@{
                id                     = $w.id
                type                   = $f.'System.WorkItemType'
                title                  = $f.'System.Title'
                state                  = $f.'System.State'
                assignedTo             = $f.'System.AssignedTo'.displayName
                descriptionHtml        = $f.'System.Description'
                acceptanceCriteriaHtml = $f.'Microsoft.VSTS.Common.AcceptanceCriteria'
                reproStepsHtml         = $f.'Microsoft.VSTS.TCM.ReproSteps'
                relations              = @($w.relations | ForEach-Object { [pscustomobject]@{ type = $_.rel; url = $_.url; name = $_.attributes.name } })
                url                    = $w._links.html.href
            })
    }
    'thread-new' {
        if (-not $Pr) { throw 'Provide -Pr.' }
        $content = Read-TextFile $ContentFile 'ContentFile'
        $apiPath = $null
        if ($Path) {
            $apiPath = '/' + ($Path.Replace('\', '/').TrimStart('/'))
            if (-not $Line) { throw 'A file thread needs -Line.' }
        }
        if ($AvoidDuplicate) {
            $r = Invoke-Ado 'GET' "$($info.repoApi)/pullRequests/$Pr/threads?$apiVersion" $null
            $wanted = $content.Trim()
            foreach ($t in @($r.value)) {
                if ($t.isDeleted) { continue }
                $first = @($t.comments | Where-Object { -not $_.isDeleted } | Sort-Object id)[0]
                if (-not $first) { continue }
                $samePlace = $true
                if ($apiPath) {
                    $samePlace = ($t.threadContext -and $t.threadContext.filePath -eq $apiPath -and $t.threadContext.rightFileStart -and $t.threadContext.rightFileStart.line -eq $Line)
                }
                if ($samePlace -and ([string]$first.content).Trim() -eq $wanted) {
                    Write-Result ([pscustomobject]@{ result = 'duplicate'; existingThread = $t.id; status = $t.status })
                    return
                }
            }
        }
        $body = @{
            comments = @(@{ parentCommentId = 0; content = $content; commentType = 1 })
            status   = $(if ($Status) { $Status } else { 'active' })
        }
        if ($apiPath) {
            $end = $(if ($EndLine) { $EndLine } else { $Line })
            $body.threadContext = @{
                filePath       = $apiPath
                rightFileStart = @{ line = $Line; offset = 1 }
                rightFileEnd   = @{ line = $end; offset = 1 }
            }
        }
        $t = Invoke-Ado 'POST' "$($info.repoApi)/pullRequests/$Pr/threads?$apiVersion" $body
        Write-Result ([pscustomobject]@{ result = 'created'; thread = $t.id; status = $t.status; url = "$($info.web)/pullrequest/$($Pr)?discussionId=$($t.id)" })
    }
    'thread-reply' {
        if (-not $Pr -or -not $Thread) { throw 'Provide -Pr and -Thread.' }
        $content = Read-TextFile $ContentFile 'ContentFile'
        if ($ExpectedComments -ge 0) {
            $t = Invoke-Ado 'GET' "$($info.repoApi)/pullRequests/$Pr/threads/$($Thread)?$apiVersion" $null
            $n = @($t.comments | Where-Object { -not $_.isDeleted -and $_.commentType -ne 'system' }).Count
            if ($n -ne $ExpectedComments) {
                Write-Result ([pscustomobject]@{ result = 'aborted'; reason = "thread has $n comments, expected $ExpectedComments (someone replied or it was already posted)"; thread = $Thread; status = $t.status })
                return
            }
        }
        $c = Invoke-Ado 'POST' "$($info.repoApi)/pullRequests/$Pr/threads/$Thread/comments?$apiVersion" @{ parentCommentId = 1; content = $content; commentType = 1 }
        $res = [pscustomobject]@{ result = 'replied'; thread = $Thread; comment = $c.id; status = $null }
        if ($Status) {
            $s = Invoke-Ado 'PATCH' "$($info.repoApi)/pullRequests/$Pr/threads/$($Thread)?$apiVersion" @{ status = $Status }
            $res.status = $s.status
        }
        Write-Result $res
    }
    'thread-status' {
        if (-not $Pr -or -not $Thread -or -not $Status) { throw 'Provide -Pr, -Thread and -Status.' }
        $s = Invoke-Ado 'PATCH' "$($info.repoApi)/pullRequests/$Pr/threads/$($Thread)?$apiVersion" @{ status = $Status }
        Write-Result ([pscustomobject]@{ result = 'ok'; thread = $Thread; status = $s.status })
    }
    'pr-create' {
        if (-not $Source -or -not $Target) { throw 'Provide -Source and -Target.' }
        $title = (Read-TextFile $TitleFile 'TitleFile').Trim()
        $description = Read-TextFile $ContentFile 'ContentFile'
        if ($description.Length -gt $DescriptionLimit) { throw "Description has $($description.Length) characters, above the limit of $DescriptionLimit. Shorten it first." }
        $body = @{
            sourceRefName = (Get-FullRef $Source)
            targetRefName = (Get-FullRef $Target)
            title         = $title
            description   = $description
            isDraft       = [bool]$Draft
        }
        if ($WorkItems) {
            $body.workItemRefs = @($WorkItems -split '[,; ]+' | Where-Object { $_ } | ForEach-Object { @{ id = [string]$_ } })
        }
        $p = Invoke-Ado 'POST' "$($info.repoApi)/pullrequests?$apiVersion" $body
        Write-Result ([pscustomobject]@{ result = 'created'; id = $p.pullRequestId; title = $p.title; draft = $p.isDraft; url = "$($info.web)/pullrequest/$($p.pullRequestId)" })
    }
    'pr-update' {
        if (-not $Pr) { throw 'Provide -Pr.' }
        $body = @{}
        if ($ContentFile) {
            $description = Read-TextFile $ContentFile 'ContentFile'
            if ($description.Length -gt $DescriptionLimit) { throw "Description has $($description.Length) characters, above the limit of $DescriptionLimit." }
            $body.description = $description
        }
        if ($TitleFile) { $body.title = (Read-TextFile $TitleFile 'TitleFile').Trim() }
        if ($body.Count -eq 0) { throw 'Nothing to update: provide -ContentFile and/or -TitleFile.' }
        $p = Invoke-Ado 'PATCH' "$($info.repoApi)/pullrequests/$($Pr)?$apiVersion" $body
        Write-Result ([pscustomobject]@{ result = 'updated'; id = $p.pullRequestId; title = $p.title; url = "$($info.web)/pullrequest/$($p.pullRequestId)" })
    }
}
