# What Windows has of its own: a folder from Explorer's menu, and a session of an agent that comes back. Nothing is on the screen.
#   powershell -ExecutionPolicy Bypass -File explorer.ps1 FOLDER
# FOLDER has rexcee.exe and rexcee_app.exe. The server and the configuration are its own, in a temporary folder.
param([string]$programs)
$bin = Join-Path $programs "rexcee.exe"; $exe = Join-Path $programs "rexcee_app.exe"
$d = Join-Path $env:TEMP ("rexcee-explorer-" + $PID); New-Item -ItemType Directory $d, "$d\a b", "$d\bin" | Out-Null
$env:REXCEE_SOCKET = "$d\near"; $env:REXCEE_CONFIG = "$d\config"; $env:Path = "$d\bin;$programs;$env:Path"
Remove-Item Env:REXCEE_BLOCK -ErrorAction SilentlyContinue
"shell = powershell.exe`n" | Set-Content -Encoding ascii "$d\config"
$script:bad = 0
function Is($what, $want, $got) {
    if ("$want" -eq "$got") { "ok   $what" } else { "FAIL $what`: wanted '$want', got '$got'"; $script:bad++ }
}
function Until($what, $want, $test) {
    foreach ($i in 1..75) { if ("$(& $test)" -eq "$want") { break }; Start-Sleep -Milliseconds 200 }
    Is $what $want (& $test)
}
function State { & $bin api state.get | ConvertFrom-Json }
function Folders { ((State).blocks | ForEach-Object { $_.folder } | Where-Object { $_ }) -join "|" }
function Start-App($words) {
    $s = "0:resize:1100,720;0:scale:1"; foreach ($f in 1..6000) { $s += ";${f}:scale:" + $(if ($f % 2) { "1.00005" } else { "1" }) }
    [IO.File]::WriteAllText("$d\script", $s); $env:CEESAFE_WINDOW_SCRIPT = "$d\script"; $env:CEESAFE_WINDOW_DUMP = "$d\picture"
    Start-Process $exe -ArgumentList $words -PassThru
}

"-- a folder"
$null = & $bin new -n first -c $d
$app = Start-App "--folder `"$d\a b`""
Until "a first start has a shell in the folder" $true { (Folders) -match "a b" }
$n = @((State).blocks).Count
$other = Start-App "--folder `"C:\`""
Is "the next one leaves it to the open window" $true $other.WaitForExit(6000)
Until "which has one more" ($n + 1) { @((State).blocks).Count }
Until "in the drive itself" $true { (Folders) -match "C:\\(\||$)" }
if (-not $other.HasExited) { $other.Kill() }
$app.Kill(); $app.WaitForExit(5000) | Out-Null

"-- an agent"
# Not a real one: a shell by its name, which runs what an agent runs when a session begins.
Copy-Item "$env:SystemRoot\System32\cmd.exe" "$d\bin\claude.exe"
[IO.File]::WriteAllText("$d\said.json", '{"session_id":"0a1b2c3d-1111-2222-3333-444455556666"}')
$hook = "cmd /c rexcee agents hello claude < `"$d\said.json`""
function Again($b) { ((& $bin api block.resume "{\`"block\`":$b}" | ConvertFrom-Json).command) -join " " }
$b = [int](& $bin new -n agents -c $d --json | ConvertFrom-Json).block
if (-not $b) { $b = (State).blocks[-1].id }
Start-Sleep 2
[IO.File]::WriteAllText("$d\hook.cmd", "@$hook`r`n")
& $bin send -b $b --enter "& '$d\hook.cmd'" | Out-Null; Start-Sleep 3
Is "a hook that the user runs says nothing" "" (Again $b)
& $bin send -b $b --enter "claude /q /k `"$d\hook.cmd`"" | Out-Null
Until "the agent's session is known" "claude --resume 0a1b2c3d-1111-2222-3333-444455556666" { Again $b }
Start-Sleep 2; Is "while it runs" "claude --resume 0a1b2c3d-1111-2222-3333-444455556666" (Again $b)
& $bin send -b $b --enter "exit" | Out-Null
Until "and forgotten once it ended" "" { Again $b }
& $bin send -b $b --enter "claude /q /k `"$d\hook.cmd`"" | Out-Null
Until "it is known once more" "claude --resume 0a1b2c3d-1111-2222-3333-444455556666" { Again $b }
& $bin server restart | Out-Null
Until "after a restart it stands at the prompt" $true { (& $bin capture -b $b --trim | Out-String) -match "> claude --resume 0a1b2c3d" }
Start-Sleep 3; Is "and stays there" "claude --resume 0a1b2c3d-1111-2222-3333-444455556666" (Again $b)
# The stand-in reads the words after --resume as nothing, and waits as a shell does.
& $bin send -b $b --enter " " | Out-Null
Until "until something runs" "" { Again $b }

& $bin server stop --forget | Out-Null; Start-Sleep 1
cmd /c "rmdir /s /q `"$d`""
if ($script:bad) { "$($script:bad) failed"; exit 1 }; "all ok"
