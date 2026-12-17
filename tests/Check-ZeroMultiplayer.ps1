param([Parameter(Mandatory)][string]$Report)
$ErrorActionPreference = 'Stop'
$run = Get-Content -Raw -LiteralPath $Report | ConvertFrom-Json
if ($run.n -ne 2 -or $run.count -ne 2) { throw 'Expected two Studio clients' }
if ($run.version -eq 2) {
    foreach ($name in 'Player1','Player2') {
        $client = $run.$name
        if ($run.phases.$name -ne 'finished') { throw "$name stopped at $($run.phases.$name)" }
        if ($client.head -ne 'UnionOperation' -or $client.visor -ne 2) { throw "$name missing synthetic ZERO" }
        if ($client.ms.frame.n -lt 30) { throw "$name missing frame samples" }
    }
}
$observer = if ($run.actor -eq 'Player1') { $run.Player2 } elseif ($run.actor -eq 'Player2') { $run.Player1 } else { throw 'Missing actor' }
if ($observer.hidden -ne 1 -or $observer.pieces -ne 16) { throw 'Missing ZERO or visible fallback' }
$observer.modes
if ($observer.modes -notmatch '(Sprint|Tactical).*Slide.*Dive.*Prone') { throw 'Observer missed a requested transition' }
$fast = if ($observer.stats.Tactical.frames -gt $observer.stats.Sprint.frames) { 'Tactical' } else { 'Sprint' }
foreach ($mode in @($fast,'Slide','Dive','Prone')) {
    $sample = $observer.stats.$mode
    if ($sample.frames -lt 3) { throw "Insufficient samples of $mode" }
    if ($null -ne $sample.inView -and $sample.inView -lt 3) { throw "Insufficient visible samples of $mode" }
    "$mode frames=$($sample.frames) intermediate=$($sample.mid) largestHipStep=$($sample.step) longestFrame=$($sample.gap)"
}
if ($observer.stats.$fast.travel -lt 3 -or $observer.stats.$fast.span -lt 0.5) { throw 'Sprint stride or travel missing' }
if ($observer.Slide -gt -2 -or $observer.Dive -gt -2 -or $observer.Prone -gt -2.7) { throw 'Incomplete low poses' }
if (!$observer.stats.Slide.mid -or !$observer.stats.Dive.mid) { throw 'Missing intermediate pose samples' }
foreach ($mode in @($fast,'Slide','Dive','Prone')) {
    if ($observer.stats.$mode.step -gt 0.72) { throw "Large observer pose step in $mode" }
    if ($observer.stats.$mode.inView -lt 3) { throw "Missing viewport confirmation for $mode" }
}
'Remote movement sampled. Inspect frame gaps and hip steps separately for smoothness.'
