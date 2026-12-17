# Only emit a Studio Edit snippet. Never launch Studio, close apps or edit settings.
[CmdletBinding()]
param([switch]$Emit)
$ErrorActionPreference = 'Stop'
$memory = Get-CimInstance -ClassName Win32_PerfFormattedData_PerfOS_Memory -OperationTimeoutSec 8
if ($null -eq $memory.AvailableMBytes -or $null -eq $memory.CommitLimit -or $null -eq $memory.CommittedBytes) {
    throw 'Memory counters unavailable. No test prepared.'
}
$free = [double]$memory.AvailableMBytes / 1024
$headroom = ([double]$memory.CommitLimit - [double]$memory.CommittedBytes) / 1GB
$editors = @(Get-Process -Name RobloxStudioBeta -ErrorAction SilentlyContinue)
$summary = 'Available RAM {0:N2} GiB, commit headroom {1:N2} GiB, Studio processes {2}' -f $free,$headroom,$editors.Count
# Conservative local test budget for two clients plus server, not a Roblox requirement.
if ($free -lt 6 -or $headroom -lt 10 -or $editors.Count -ne 1) {
    throw "$summary. Need one existing editor, 6 GiB available RAM and 10 GiB commit headroom. No test prepared."
}
if (!$Emit) {
    $summary
    return
}
$template = Get-Content -Raw -LiteralPath (Join-Path $PSScriptRoot 'ZeroMultiplayer.studio.luau')
$marker = 'local preparedAt = 0 -- MEMORY_PREFLIGHT'
if (!$template.Contains($marker)) { throw 'Missing preflight marker.' }
$stamp = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds()
$template.Replace($marker, "local preparedAt = $stamp")
