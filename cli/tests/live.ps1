# The command line and the server on Windows, with real programs, at a socket of their own:
#   powershell -ExecutionPolicy Bypass -File live.ps1 path\to\rexcee.exe
param([string]$bin)
$env:REXCEE_SOCKET = Join-Path $env:TEMP ("rexcee-live-" + $PID + ".sock")
Remove-Item Env:REXCEE_BLOCK -ErrorAction SilentlyContinue
$script:bad = 0
function Is($what, $want, $got) {
    if ("$want" -eq "$got") { "ok   $what" } else { "FAIL $what`: wanted '$want', got '$got'"; $script:bad++ }
}
function Until($what, $test) {
    foreach ($i in 1..100) { if (& $test) { "ok   $what"; return }; Start-Sleep -Milliseconds 100 }
    "FAIL $what"; $script:bad++
}
& $bin server status 2>$null | Out-Null; Is 'no server yet' 1 $LASTEXITCODE
$session = & $bin new -n work; Is 'a session is made' 0 $LASTEXITCODE
Until 'a shell shows its prompt' { (& $bin capture --trim) -match 'PS ' }
& $bin send --enter 'echo sum-$(40+2)' | Out-Null
Until 'a shell runs what is typed' { (& $bin capture --trim) -match '^sum-42' }
& $bin run --wait -- cmd /c exit 7 | Out-Null; Is 'the status comes through' 7 $LASTEXITCODE
& $bin run --wait -- cmd /c exit 0 | Out-Null; Is 'a quick program is not missed' 0 $LASTEXITCODE
$kept = & $bin run --keep-open -- cmd /c 'echo last words'
Until 'the last output is kept' { (& $bin capture -b $kept --trim) -match 'last words' }
Until 'a kept block is told as ended' { (& $bin ls) -match "$kept .*ended" }
& $bin close $kept | Out-Null; Is 'it is closed' 0 $LASTEXITCODE
$much = & $bin run --keep-open -- cmd /c 'for /l %i in (1,1,3000) do @echo line %i'
Until 'much output comes to its end' { (& $bin capture -b $much --trim) -match '^line 3000' }
& $bin close $much | Out-Null
$long = & $bin run -- ping -t 127.0.0.1
Until 'a program goes on' { (& $bin capture -b $long --trim) -match '127.0.0.1' }
$before = @(Get-Process ping -ErrorAction SilentlyContinue).Count
& $bin close $long | Out-Null
Until 'closing a block ends its program' { @(Get-Process ping -ErrorAction SilentlyContinue).Count -lt $before }
& $bin server run 2>$null | Out-Null; Is 'no second server' 1 $LASTEXITCODE
& $bin server stop | Out-Null
Until 'the server ended' { & $bin server status 2>$null | Out-Null; $LASTEXITCODE -eq 1 }
Remove-Item "$env:REXCEE_SOCKET*" -ErrorAction SilentlyContinue
if ($script:bad) { "$($script:bad) failed"; exit 1 }
