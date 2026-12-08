<#
.SYNOPSIS
  Adaptador minimo da API REST do Azure DevOps para as skills da esteira.

.DESCRIPTION
  Uma acao por chamada; saida sempre em JSON (stdout em UTF-8, ou -Saida <arquivo>).

  Acoes de leitura : url, eu, pr, threads, prs-ativos, workitem
  Acoes de escrita : thread-novo, thread-responder, thread-status, pr-criar, pr-descricao

  Regras de seguranca embutidas:
  - O PAT vem de variavel de ambiente (nome em -VarPat). Le primeiro o nivel User
    (o valor do processo pode estar velho depois de um setx) e depois o do processo.
    O valor nunca e impresso.
  - Textos (comentarios, descricao) sao lidos de arquivo UTF-8 (-ArquivoConteudo) e
    enviados como bytes UTF-8. Este script e ASCII de proposito: o PowerShell 5.1 le
    script sem BOM como ANSI e estragaria qualquer literal acentuado.
  - thread-novo com -EvitarDuplicado e thread-responder com -ComentariosEsperados
    conferem o estado atual por GET antes de escrever.
  - pr-criar e pr-descricao recusam descricao acima de -LimiteDescricao (padrao 4000).

  Compativel com Windows PowerShell 5.1 e PowerShell 7.

.EXAMPLE
  powershell -NoProfile -ExecutionPolicy Bypass -File ado.ps1 -Acao pr -Pr 10956
.EXAMPLE
  powershell -NoProfile -ExecutionPolicy Bypass -File ado.ps1 -Acao thread-novo -Pr 10956 -Caminho src/a.cs -Linha 42 -ArquivoConteudo achado1.md -EvitarDuplicado
#>
param(
    [Parameter(Mandatory = $true)]
    [ValidateSet('url', 'eu', 'pr', 'threads', 'prs-ativos', 'workitem', 'thread-novo', 'thread-responder', 'thread-status', 'pr-criar', 'pr-descricao')]
    [string]$Acao,
    [string]$RemoteUrl,
    [int]$Pr,
    [int]$Thread,
    [int]$Id,
    [string]$ArquivoConteudo,
    [string]$Caminho,
    [int]$Linha,
    [int]$LinhaFim,
    [ValidateSet('', 'active', 'pending', 'fixed', 'wontFix', 'closed', 'byDesign')]
    [string]$Status = '',
    [string]$Origem,
    [string]$Destino,
    [string]$Titulo,
    [string]$ArquivoTitulo,
    [string]$WorkItens,
    [switch]$Rascunho,
    [switch]$EvitarDuplicado,
    [int]$ComentariosEsperados = -1,
    [switch]$IncluirSistema,
    [int]$LimiteDescricao = 4000,
    [string]$VarPat = 'ADO_PAT',
    [string]$Saida
)

$ErrorActionPreference = 'Stop'
$utf8 = New-Object System.Text.UTF8Encoding($false)
[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
[Net.ServicePointManager]::Expect100Continue = $false
$apiVersion = 'api-version=7.1'

function Write-Resultado($obj) {
    $json = $obj | ConvertTo-Json -Depth 12
    if ($Saida) {
        [System.IO.File]::WriteAllText($Saida, $json, $utf8)
        Write-Output "ok: $Saida"
    }
    else {
        [Console]::OutputEncoding = $utf8
        Write-Output $json
    }
}

function Get-Remote {
    if ($RemoteUrl) { return $RemoteUrl.Trim() }
    $r = (& git remote get-url origin 2>$null)
    if (-not $r) { throw 'Sem -RemoteUrl e sem "git remote get-url origin" no diretorio atual.' }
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
        throw "Remote nao reconhecido como Azure DevOps: $remote"
    }
    $repo = $repo -replace '\.git$', ''
    $org = [uri]::UnescapeDataString($org)
    $proj = [uri]::UnescapeDataString($proj)
    $repo = [uri]::UnescapeDataString($repo)
    $orgE = [uri]::EscapeDataString($org)
    $projE = [uri]::EscapeDataString($proj)
    $repoE = [uri]::EscapeDataString($repo)
    return [pscustomobject]@{
        organizacao = $org
        projeto     = $proj
        repositorio = $repo
        orgBase     = "https://dev.azure.com/$orgE"
        apiProjeto  = "https://dev.azure.com/$orgE/$projE/_apis"
        apiRepo     = "https://dev.azure.com/$orgE/$projE/_apis/git/repositories/$repoE"
        web         = "https://dev.azure.com/$orgE/$projE/_git/$repoE"
    }
}

function Get-Pat {
    $v = [Environment]::GetEnvironmentVariable($VarPat, 'User')
    if (-not $v) { $v = [Environment]::GetEnvironmentVariable($VarPat, 'Process') }
    if (-not $v) {
        throw "Variavel de ambiente $VarPat nao encontrada. Crie um PAT (Code: Read & Write; Pull Request Threads: Read & Write; Work Items: Read) e rode no seu terminal: setx $VarPat ""<seu PAT>"""
    }
    return $v
}

function Invoke-Ado([string]$metodo, [string]$url, $corpo) {
    $pat = Get-Pat
    $auth = [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes(':' + $pat))
    $headers = @{ Authorization = "Basic $auth"; Accept = 'application/json' }
    $params = @{
        Method          = $metodo
        Uri             = $url
        Headers         = $headers
        TimeoutSec      = 60
        UseBasicParsing = $true
    }
    if ($null -ne $corpo) {
        $json = $corpo | ConvertTo-Json -Depth 12 -Compress
        $params.Body = $utf8.GetBytes($json)
        $params.ContentType = 'application/json; charset=utf-8'
    }
    try {
        $resp = Invoke-WebRequest @params
    }
    catch {
        $codigo = $null
        try { $codigo = [int]$_.Exception.Response.StatusCode } catch { }
        $detalhe = $_.ErrorDetails.Message
        if (-not $detalhe) { $detalhe = $_.Exception.Message }
        $dica = ''
        if ($codigo -eq 401) { $dica = ' (PAT invalido ou expirado)' }
        elseif ($codigo -eq 403) { $dica = ' (PAT sem o escopo necessario para esta acao)' }
        elseif ($codigo -eq 404) { $dica = ' (recurso nao encontrado)' }
        if ($detalhe.Length -gt 600) { $detalhe = $detalhe.Substring(0, 600) }
        throw "HTTP $codigo$dica em $metodo $url :: $detalhe"
    }
    $ms = New-Object System.IO.MemoryStream
    $resp.RawContentStream.Position = 0
    $resp.RawContentStream.CopyTo($ms)
    $texto = $utf8.GetString($ms.ToArray())
    if ([string]::IsNullOrWhiteSpace($texto)) { return $null }
    return ($texto | ConvertFrom-Json)
}

function Read-Conteudo {
    if (-not $ArquivoConteudo) { throw 'Informe -ArquivoConteudo (arquivo UTF-8 com o texto).' }
    $t = [System.IO.File]::ReadAllText((Resolve-Path $ArquivoConteudo).Path, $utf8)
    return $t.TrimStart([char]0xFEFF)
}

function Get-RefCompleta([string]$b) {
    if ($b.StartsWith('refs/')) { return $b }
    return 'refs/heads/' + $b
}

function ConvertTo-ThreadResumo($t) {
    $ctx = $t.threadContext
    $arq = $null; $li = $null; $lf = $null
    if ($ctx -and $ctx.filePath) {
        $arq = $ctx.filePath
        if ($ctx.rightFileStart) { $li = $ctx.rightFileStart.line }
        if ($ctx.rightFileEnd) { $lf = $ctx.rightFileEnd.line }
    }
    $coms = @()
    foreach ($c in @($t.comments)) {
        if ($c.isDeleted) { continue }
        $coms += [pscustomobject]@{
            id       = $c.id
            pai      = $c.parentCommentId
            autor    = $c.author.displayName
            autorId  = $c.author.id
            data     = $c.publishedDate
            tipo     = $c.commentType
            texto    = $c.content
        }
    }
    return [pscustomobject]@{
        id          = $t.id
        status      = $t.status
        arquivo     = $arq
        linha       = $li
        linhaFim    = $lf
        criada      = $t.publishedDate
        comentarios = $coms
    }
}

function Test-ThreadSistema($t) {
    $cs = @($t.comments | Where-Object { -not $_.isDeleted })
    if ($cs.Count -eq 0) { return $true }
    $naoSistema = @($cs | Where-Object { $_.commentType -ne 'system' })
    return ($naoSistema.Count -eq 0)
}

$info = $null
if ($Acao -ne 'url') { $info = Get-AdoInfo (Get-Remote) }

switch ($Acao) {
    'url' {
        Write-Resultado (Get-AdoInfo (Get-Remote))
    }
    'eu' {
        $r = Invoke-Ado 'GET' "$($info.orgBase)/_apis/connectionData" $null
        Write-Resultado ([pscustomobject]@{ id = $r.authenticatedUser.id; nome = $r.authenticatedUser.providerDisplayName })
    }
    'pr' {
        if (-not $Pr) { throw 'Informe -Pr.' }
        $p = Invoke-Ado 'GET' "$($info.apiRepo)/pullrequests/$($Pr)?$apiVersion" $null
        $wi = $null
        try { $wi = Invoke-Ado 'GET' "$($info.apiRepo)/pullrequests/$Pr/workitems?$apiVersion" $null } catch { }
        Write-Resultado ([pscustomobject]@{
                id                = $p.pullRequestId
                titulo            = $p.title
                status            = $p.status
                rascunho          = $p.isDraft
                autor             = $p.createdBy.displayName
                autorId           = $p.createdBy.id
                criado            = $p.creationDate
                origem            = ($p.sourceRefName -replace '^refs/heads/', '')
                destino           = ($p.targetRefName -replace '^refs/heads/', '')
                commitOrigem      = $p.lastMergeSourceCommit.commitId
                commitDestino     = $p.lastMergeTargetCommit.commitId
                mergeStatus       = $p.mergeStatus
                descricao         = $p.description
                revisores         = @($p.reviewers | ForEach-Object { [pscustomobject]@{ nome = $_.displayName; voto = $_.vote; obrigatorio = $_.isRequired } })
                workItems         = @($wi.value | ForEach-Object { $_.id })
                url               = "$($info.web)/pullrequest/$($p.pullRequestId)"
            })
    }
    'threads' {
        if (-not $Pr) { throw 'Informe -Pr.' }
        $r = Invoke-Ado 'GET' "$($info.apiRepo)/pullRequests/$Pr/threads?$apiVersion" $null
        $lista = @()
        foreach ($t in @($r.value)) {
            if ($t.isDeleted) { continue }
            if (-not $IncluirSistema -and (Test-ThreadSistema $t)) { continue }
            $lista += ConvertTo-ThreadResumo $t
        }
        Write-Resultado ([pscustomobject]@{ pr = $Pr; total = $lista.Count; threads = $lista })
    }
    'prs-ativos' {
        $url = "$($info.apiRepo)/pullrequests?searchCriteria.status=active&`$top=200&$apiVersion"
        if ($Destino) { $url += '&searchCriteria.targetRefName=' + [uri]::EscapeDataString((Get-RefCompleta $Destino)) }
        $r = Invoke-Ado 'GET' $url $null
        Write-Resultado @($r.value | ForEach-Object {
                [pscustomobject]@{
                    id      = $_.pullRequestId
                    titulo  = $_.title
                    autor   = $_.createdBy.displayName
                    origem  = ($_.sourceRefName -replace '^refs/heads/', '')
                    destino = ($_.targetRefName -replace '^refs/heads/', '')
                    url     = "$($info.web)/pullrequest/$($_.pullRequestId)"
                }
            })
    }
    'workitem' {
        if (-not $Id) { throw 'Informe -Id.' }
        $w = Invoke-Ado 'GET' "$($info.apiProjeto)/wit/workitems/$($Id)?`$expand=all&$apiVersion" $null
        $f = $w.fields
        Write-Resultado ([pscustomobject]@{
                id                = $w.id
                tipo              = $f.'System.WorkItemType'
                titulo            = $f.'System.Title'
                estado            = $f.'System.State'
                responsavel       = $f.'System.AssignedTo'.displayName
                descricaoHtml     = $f.'System.Description'
                criteriosAceiteHtml = $f.'Microsoft.VSTS.Common.AcceptanceCriteria'
                reproHtml         = $f.'Microsoft.VSTS.TCM.ReproSteps'
                relacoes          = @($w.relations | ForEach-Object { [pscustomobject]@{ tipo = $_.rel; url = $_.url; nome = $_.attributes.name } })
                url               = $w._links.html.href
            })
    }
    'thread-novo' {
        if (-not $Pr) { throw 'Informe -Pr.' }
        $conteudo = Read-Conteudo
        $caminhoApi = $null
        if ($Caminho) {
            $caminhoApi = '/' + ($Caminho.Replace('\', '/').TrimStart('/'))
            if (-not $Linha) { throw 'Thread em arquivo exige -Linha.' }
        }
        if ($EvitarDuplicado) {
            $r = Invoke-Ado 'GET' "$($info.apiRepo)/pullRequests/$Pr/threads?$apiVersion" $null
            $alvo = $conteudo.Trim()
            foreach ($t in @($r.value)) {
                if ($t.isDeleted) { continue }
                $primeiro = @($t.comments | Where-Object { -not $_.isDeleted } | Sort-Object id)[0]
                if (-not $primeiro) { continue }
                $mesmoLugar = $true
                if ($caminhoApi) {
                    $mesmoLugar = ($t.threadContext -and $t.threadContext.filePath -eq $caminhoApi -and $t.threadContext.rightFileStart -and $t.threadContext.rightFileStart.line -eq $Linha)
                }
                if ($mesmoLugar -and ([string]$primeiro.content).Trim() -eq $alvo) {
                    Write-Resultado ([pscustomobject]@{ resultado = 'duplicado'; threadExistente = $t.id; status = $t.status })
                    return
                }
            }
        }
        $corpo = @{
            comments = @(@{ parentCommentId = 0; content = $conteudo; commentType = 1 })
            status   = $(if ($Status) { $Status } else { 'active' })
        }
        if ($caminhoApi) {
            $fim = $(if ($LinhaFim) { $LinhaFim } else { $Linha })
            $corpo.threadContext = @{
                filePath       = $caminhoApi
                rightFileStart = @{ line = $Linha; offset = 1 }
                rightFileEnd   = @{ line = $fim; offset = 1 }
            }
        }
        $t = Invoke-Ado 'POST' "$($info.apiRepo)/pullRequests/$Pr/threads?$apiVersion" $corpo
        Write-Resultado ([pscustomobject]@{ resultado = 'criado'; thread = $t.id; status = $t.status; url = "$($info.web)/pullrequest/$($Pr)?discussionId=$($t.id)" })
    }
    'thread-responder' {
        if (-not $Pr -or -not $Thread) { throw 'Informe -Pr e -Thread.' }
        $conteudo = Read-Conteudo
        if ($ComentariosEsperados -ge 0) {
            $t = Invoke-Ado 'GET' "$($info.apiRepo)/pullRequests/$Pr/threads/$($Thread)?$apiVersion" $null
            $n = @($t.comments | Where-Object { -not $_.isDeleted -and $_.commentType -ne 'system' }).Count
            if ($n -ne $ComentariosEsperados) {
                Write-Resultado ([pscustomobject]@{ resultado = 'abortado'; motivo = "thread tem $n comentarios, esperado $ComentariosEsperados (alguem respondeu ou ja houve postagem)"; thread = $Thread; status = $t.status })
                return
            }
        }
        $c = Invoke-Ado 'POST' "$($info.apiRepo)/pullRequests/$Pr/threads/$Thread/comments?$apiVersion" @{ parentCommentId = 1; content = $conteudo; commentType = 1 }
        $res = [pscustomobject]@{ resultado = 'respondido'; thread = $Thread; comentario = $c.id; status = $null }
        if ($Status) {
            $s = Invoke-Ado 'PATCH' "$($info.apiRepo)/pullRequests/$Pr/threads/$($Thread)?$apiVersion" @{ status = $Status }
            $res.status = $s.status
        }
        Write-Resultado $res
    }
    'thread-status' {
        if (-not $Pr -or -not $Thread -or -not $Status) { throw 'Informe -Pr, -Thread e -Status.' }
        $s = Invoke-Ado 'PATCH' "$($info.apiRepo)/pullRequests/$Pr/threads/$($Thread)?$apiVersion" @{ status = $Status }
        Write-Resultado ([pscustomobject]@{ resultado = 'ok'; thread = $Thread; status = $s.status })
    }
    'pr-criar' {
        if (-not $Origem -or -not $Destino) { throw 'Informe -Origem e -Destino.' }
        if ($ArquivoTitulo) { $Titulo = ([System.IO.File]::ReadAllText((Resolve-Path $ArquivoTitulo).Path, $utf8)).Trim().TrimStart([char]0xFEFF) }
        if (-not $Titulo) { throw 'Informe -Titulo ou -ArquivoTitulo (use arquivo quando houver acento).' }
        $descricao = Read-Conteudo
        if ($descricao.Length -gt $LimiteDescricao) { throw "Descricao com $($descricao.Length) caracteres, acima do limite de $LimiteDescricao. Resuma antes de criar." }
        $corpo = @{
            sourceRefName = (Get-RefCompleta $Origem)
            targetRefName = (Get-RefCompleta $Destino)
            title         = $Titulo
            description   = $descricao
            isDraft       = [bool]$Rascunho
        }
        if ($WorkItens) {
            $corpo.workItemRefs = @($WorkItens -split '[,; ]+' | Where-Object { $_ } | ForEach-Object { @{ id = [string]$_ } })
        }
        $p = Invoke-Ado 'POST' "$($info.apiRepo)/pullrequests?$apiVersion" $corpo
        Write-Resultado ([pscustomobject]@{ resultado = 'criado'; id = $p.pullRequestId; titulo = $p.title; rascunho = $p.isDraft; url = "$($info.web)/pullrequest/$($p.pullRequestId)" })
    }
    'pr-descricao' {
        if (-not $Pr) { throw 'Informe -Pr.' }
        $corpo = @{}
        if ($ArquivoConteudo) {
            $descricao = Read-Conteudo
            if ($descricao.Length -gt $LimiteDescricao) { throw "Descricao com $($descricao.Length) caracteres, acima do limite de $LimiteDescricao." }
            $corpo.description = $descricao
        }
        if ($ArquivoTitulo) { $corpo.title = ([System.IO.File]::ReadAllText((Resolve-Path $ArquivoTitulo).Path, $utf8)).Trim().TrimStart([char]0xFEFF) }
        elseif ($Titulo) { $corpo.title = $Titulo }
        if ($corpo.Count -eq 0) { throw 'Nada para atualizar: informe -ArquivoConteudo e/ou -Titulo/-ArquivoTitulo.' }
        $p = Invoke-Ado 'PATCH' "$($info.apiRepo)/pullrequests/$($Pr)?$apiVersion" $corpo
        Write-Resultado ([pscustomobject]@{ resultado = 'atualizado'; id = $p.pullRequestId; titulo = $p.title; url = "$($info.web)/pullrequest/$($p.pullRequestId)" })
    }
}
