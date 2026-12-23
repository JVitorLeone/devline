# Runs scripts/ado.ps1 with its requests sent to the local test server in DEVLINE_TEST_SERVER.
$ErrorActionPreference = 'Stop'
function Invoke-WebRequest($Method, $Uri, $Headers, $TimeoutSec, [switch]$UseBasicParsing, $Body, $ContentType) {
    $PSBoundParameters.Uri = ([string]$Uri).Replace('https://dev.azure.com', $env:DEVLINE_TEST_SERVER)
    Microsoft.PowerShell.Utility\Invoke-WebRequest @PSBoundParameters
}
& (Join-Path (Split-Path $PSScriptRoot) 'scripts\ado.ps1') @args
