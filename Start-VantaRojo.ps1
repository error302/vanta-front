param([switch]$Check)
$ErrorActionPreference = 'Stop'
$port = 34872
$address = '127.0.0.1'
$project = Join-Path $PSScriptRoot 'default.project.json'
$config = Get-Content -LiteralPath $project -Raw | ConvertFrom-Json
if ($config.name -ne 'VANTA_FRONT' -or @($config.servePlaceIds).Count -ne 1 -or $config.servePlaceIds[0] -ne 85291622942077) {
    throw 'Refusing to serve: canonical VANTA_FRONT place restriction is missing.'
}
$existing = [System.Net.NetworkInformation.IPGlobalProperties]::GetIPGlobalProperties().GetActiveTcpListeners() |
    Where-Object { $_.Port -eq $port }
if ($existing) {
    & python (Join-Path $PSScriptRoot 'scripts/studio/verify_rojo.py')
    if ($LASTEXITCODE -ne 0) {
        throw "Port $port did not verify the canonical VANTA_FRONT project. No changes made."
    }
    return
}
if ($Check) { throw 'VANTA_FRONT Rojo is offline.' }
Write-Output 'Connect the Rojo plugin only in vanta front 85291622942077. Press Ctrl+C here to stop.'
& rojo serve $project --address $address --port $port
exit $LASTEXITCODE
