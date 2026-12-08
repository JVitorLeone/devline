<#
.SYNOPSIS
  Decide quais regras de review se aplicam a uma lista de arquivos alterados.

.DESCRIPTION
  Le os arquivos .md das pastas de regras (frontmatter YAML simples), ignora regras com
  status deprecated e devolve um JSON com:
    aplicaveis    regras com glob que casam com pelo menos um arquivo (com a lista de arquivos)
    pr            regras sem glob (avaliadas sobre o PR inteiro, sempre inline)
    naoAplicaveis ids de regras com glob que nao casaram com nenhum arquivo
    invalidas     arquivos .md sem frontmatter valido (sem id)

  Quando o mesmo id aparece em mais de uma pasta, vale a pasta listada por ULTIMO
  (passe a pasta de regras-base primeiro e as do repositorio depois).

  Compativel com Windows PowerShell 5.1 e PowerShell 7. Arquivo em ASCII de proposito.

.EXAMPLE
  powershell -NoProfile -ExecutionPolicy Bypass -File filtrar-regras.ps1 -DirRegras docs/code-review/rules -ArquivoLista arquivos.txt
#>
param(
    [Parameter(Mandatory = $true)][string[]]$DirRegras,
    [string]$ArquivoLista,
    [string[]]$Arquivos,
    [string]$Saida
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

function Get-ValorEscalar([string]$v) {
    $v = $v.Trim()
    if ($v.Length -ge 2 -and (($v.StartsWith('"') -and $v.EndsWith('"')) -or ($v.StartsWith("'") -and $v.EndsWith("'")))) {
        $v = $v.Substring(1, $v.Length - 2)
    }
    return $v
}

function Get-ListaInline([string]$v) {
    $v = $v.Trim()
    if ($v -eq '' -or $v -eq '[]' -or $v -eq '~' -or $v -eq 'null') { return @() }
    if ($v.StartsWith('[') -and $v.EndsWith(']')) {
        $inner = $v.Substring(1, $v.Length - 2)
        $itens = @()
        foreach ($m in [regex]::Matches($inner, '"([^"]*)"|''([^'']*)''|([^,\s][^,]*)')) {
            if ($m.Groups[1].Success) { $itens += $m.Groups[1].Value }
            elseif ($m.Groups[2].Success) { $itens += $m.Groups[2].Value }
            else { $t = $m.Groups[3].Value.Trim(); if ($t -ne '') { $itens += $t } }
        }
        return $itens
    }
    return @(Get-ValorEscalar $v)
}

function Read-Frontmatter([string]$caminho) {
    $texto = [System.IO.File]::ReadAllText($caminho, $utf8)
    $texto = $texto.TrimStart([char]0xFEFF)
    $linhas = $texto -split "`r?`n"
    if ($linhas.Count -lt 2 -or $linhas[0].Trim() -ne '---') { return $null }
    $fm = @{}
    $chaveLista = $null
    for ($k = 1; $k -lt $linhas.Count; $k++) {
        $l = $linhas[$k]
        if ($l.Trim() -eq '---') { break }
        if ($chaveLista -and $l -match '^\s+-\s+(.*)$') {
            $fm[$chaveLista] = @($fm[$chaveLista]) + @(Get-ValorEscalar $matches[1])
            continue
        }
        $chaveLista = $null
        if ($l -match '^([A-Za-z_][A-Za-z0-9_\-]*)\s*:\s*(.*)$') {
            $chave = $matches[1]
            $valor = $matches[2]
            $semComentario = ($valor -replace '\s+#.*$', '')
            if ($semComentario.Trim() -eq '') {
                $fm[$chave] = @()
                $chaveLista = $chave
            }
            elseif ($chave -eq 'glob') {
                $fm[$chave] = @(Get-ListaInline $semComentario)
            }
            else {
                $fm[$chave] = Get-ValorEscalar $semComentario
            }
        }
    }
    return $fm
}

# ---- arquivos alterados
$lista = @()
if ($ArquivoLista) {
    $lista += [System.IO.File]::ReadAllLines((Resolve-Path $ArquivoLista).Path, $utf8)
}
# Com "powershell -File", uma lista "a","b" chega como um texto so "a,b": separar por virgula.
if ($Arquivos) { foreach ($a in $Arquivos) { $lista += ($a -split ',') } }
$lista = @($lista | ForEach-Object { $_.Trim().Replace('\', '/').TrimStart('/') } | Where-Object { $_ -ne '' } | Select-Object -Unique)

# ---- regras (ultima pasta vence em id repetido)
$porId = [ordered]@{}
$invalidas = @()
foreach ($dir in $DirRegras) {
    if (-not (Test-Path $dir)) { throw "Pasta de regras nao encontrada: $dir" }
    foreach ($arq in (Get-ChildItem -Path $dir -Filter *.md -File | Sort-Object Name)) {
        if ($arq.Name.StartsWith('_')) { continue }
        $fm = Read-Frontmatter $arq.FullName
        if ($null -eq $fm -or -not $fm.ContainsKey('id') -or [string]::IsNullOrWhiteSpace([string]$fm['id'])) {
            $invalidas += $arq.FullName
            continue
        }
        $status = if ($fm.ContainsKey('status')) { [string]$fm['status'] } else { 'active' }
        if ($status -eq 'deprecated') {
            if ($porId.Contains($fm['id'])) { $porId.Remove($fm['id']) }
            continue
        }
        $globs = @()
        if ($fm.ContainsKey('glob')) { $globs = @($fm['glob'] | Where-Object { $_ -and ([string]$_).Trim() -ne '' }) }
        $porId[[string]$fm['id']] = [pscustomobject]@{
            id        = [string]$fm['id']
            title     = [string]$fm['title']
            severity  = if ($fm.ContainsKey('severity')) { [string]$fm['severity'] } else { 'warning' }
            category  = if ($fm.ContainsKey('category')) { [string]$fm['category'] } else { 'outros' }
            avaliacao = if ($fm.ContainsKey('avaliacao')) { [string]$fm['avaliacao'] } else { 'lote' }
            glob      = $globs
            caminho   = $arq.FullName
        }
    }
}

$aplicaveis = @()
$pr = @()
$naoAplicaveis = @()
$opt = [System.Text.RegularExpressions.RegexOptions]::IgnoreCase
foreach ($r in $porId.Values) {
    if ($r.glob.Count -eq 0) {
        $pr += [pscustomobject]@{ id = $r.id; title = $r.title; severity = $r.severity; category = $r.category; avaliacao = 'inline'; caminho = $r.caminho }
        continue
    }
    $regexes = @($r.glob | ForEach-Object { New-Object System.Text.RegularExpressions.Regex((ConvertTo-GlobRegex $_), $opt) })
    $casam = @()
    foreach ($f in $lista) {
        foreach ($rx in $regexes) { if ($rx.IsMatch($f)) { $casam += $f; break } }
    }
    if ($casam.Count -gt 0) {
        $aplicaveis += [pscustomobject]@{ id = $r.id; title = $r.title; severity = $r.severity; category = $r.category; avaliacao = $r.avaliacao; caminho = $r.caminho; arquivos = $casam }
    }
    else {
        $naoAplicaveis += $r.id
    }
}

$resultado = [pscustomobject]@{
    totalRegras   = $porId.Count
    totalArquivos = $lista.Count
    aplicaveis    = $aplicaveis
    pr            = $pr
    naoAplicaveis = $naoAplicaveis
    invalidas     = $invalidas
}
$json = $resultado | ConvertTo-Json -Depth 8
if ($Saida) {
    [System.IO.File]::WriteAllText($Saida, $json, $utf8)
    Write-Output "ok: $Saida"
}
else {
    [Console]::OutputEncoding = $utf8
    Write-Output $json
}
