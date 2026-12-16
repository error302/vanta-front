param([switch]$Check)
$ErrorActionPreference = 'Stop'
$port = 34872
$address = '127.0.0.1'
$project = Join-Path $PSScriptRoot 'default.project.json'
$existing = [System.Net.NetworkInformation.IPGlobalProperties]::GetIPGlobalProperties().GetActiveTcpListeners() |
    Where-Object { $_.Port -eq $port }
if ($existing) {
    $reply = Invoke-WebRequest -Uri "http://${address}:$port/api/rojo" -TimeoutSec 4 -NoProxy
    $body = if ($reply.Content -is [byte[]]) { [Text.Encoding]::UTF8.GetString($reply.Content) } else { [string]$reply.Content }
    if ($body -notmatch 'projectName.{0,5}VANTA_FRONT\b' -or $body -notmatch 'serverVersion') {
        throw "Port $port is in use by another service. No changes made."
    }
    Write-Output "VANTA_FRONT is already available on ${address}:$port."
    return
}
if ($Check) { throw 'VANTA_FRONT Rojo is offline.' }
Write-Output 'Connect the Rojo plugin only in vanta front 85291622942077. Press Ctrl+C here to stop.'
& rojo serve $project --address $address --port $port
exit $LASTEXITCODE
