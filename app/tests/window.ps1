# The app's window on Windows, with nothing on the screen: several windows, addresses, the form, folders, the hidden bar, the background.
#   powershell -ExecutionPolicy Bypass -File window.ps1 FOLDER [PICTURES] [SSH]
# SSH stands for ssh, as in cli/tests/live.ps1; without it blocks of another computer are left out.
# FOLDER has rexcee.exe and rexcee_app.exe. The server and the configuration are its own, in a temporary folder.
param([string]$programs, [string]$pictures = "", [string]$ssh = "")
$bin = Join-Path $programs "rexcee.exe"; $exe = Join-Path $programs "rexcee_app.exe"
$d = Join-Path $env:TEMP ("rexcee-window-" + $PID); New-Item -ItemType Directory $d | Out-Null
$env:REXCEE_SOCKET = "$d\near"; $env:REXCEE_CONFIG = "$d\config"
Remove-Item Env:REXCEE_BLOCK -ErrorAction SilentlyContinue
$script:bad = 0; $script:app = $null
function Is($what, $want, $got) {
    if ("$want" -eq "$got") { "ok   $what" } else { "FAIL $what`: wanted '$want', got '$got'"; $script:bad++ }
}
function Until($what, $want, $test) {
    foreach ($i in 1..60) { if ("$(& $test)" -eq "$want") { break }; Start-Sleep -Milliseconds 200 }
    Is $what $want (& $test)
}
function Clients { & $bin api client.list | ConvertFrom-Json | ForEach-Object { $_ } }
function State { & $bin api state.get | ConvertFrom-Json }
function Count { @(Clients).Count }
# Open STEPS…: the app in a window that nobody sees, with `FRAME:what` steps. Its words go behind `--address`.
function Open($steps, $address) {
    $s = "0:resize:1100,720;0:scale:1"
    foreach ($f in 1..6000) { $s += ";${f}:scale:" + $(if ($f % 2) { "1.00005" } else { "1" }); foreach ($one in $steps) { if ($one.StartsWith("${f}:")) { $s += ";$one" } } }
    [IO.File]::WriteAllText("$d\script", $s); $env:CEESAFE_WINDOW_SCRIPT = "$d\script"; $env:CEESAFE_WINDOW_DUMP = "$d\picture"
    $script:app = if ($address) { Start-Process $exe -ArgumentList "--address `"$address`"" -PassThru } else { Start-Process $exe -PassThru }
}
# The file is written anew with each frame: one that is not whole is taken again. 1100 by 720 points of 4 bytes, and a line before them.
# It is read so that the app may write it meanwhile: when it cannot, its window cannot be drawn, and it ends.
function Picture($name) {
    if (-not $pictures) { return }
    foreach ($i in 1..100) {
        $from = [IO.File]::Open("$d\picture", "Open", "Read", "ReadWrite, Delete"); $all = New-Object IO.MemoryStream
        $from.CopyTo($all); $from.Close()
        if ($all.Length -gt 1100 * 720 * 4) { [IO.File]::WriteAllBytes((Join-Path $pictures "$name.ppm"), $all.ToArray()); return }
        Start-Sleep -Milliseconds 15
    }
}
function Shut { if ($script:app -and -not $script:app.HasExited) { $script:app.Kill(); $script:app.WaitForExit(5000) | Out-Null }; Until "no window is left" 0 { Count } }
# Another start of the program with an address, which is to end by itself.
function Visit($address) { $other = Start-Process $exe -ArgumentList "--address `"$address`"" -PassThru; if ($other.WaitForExit(6000)) { "ends" } else { $other.Kill(); "stays" } }

New-Item -ItemType Directory "$d\one", "$d\two" | Out-Null
"key f5 = settings`nkey f6 = folder-recent`nkey f7 = block-aside`n" | Set-Content -Encoding ascii "$d\config"
$null = & $bin new -n one -c "$d\one"; $null = & $bin new -n "two words" -c "$d\two"
$s = State; $one = $s.sessions[0].id; $two = $s.sessions[1].id

"-- addresses"
Open @() "rexcee://session/one"
Until "a first start shows what its address names" $one { (Clients).session }
Is "the next has the open window show it, and ends" ends (Visit "rexcee://session/two%20words")
Until "that shows it" $two { (Clients).session }
Is "there is one window" 1 (Count)
Is "it has the computer's name" $env:COMPUTERNAME (Clients).name

"-- several windows"
$main = (Clients).client; $before = @((State).sessions).Count
& $bin do -C $main app-window-new | Out-Null
Until "another window opens" 2 { Count }
Until "with a session of its own" ($before + 1) { @((State).sessions).Count }
$new = @(Clients)[-1].client; & $bin do -C $new app-window-close | Out-Null
Until "it closes" 1 { Count }
& $bin do -C $main session-out | Out-Null
Until "a session shows in another window" 2 { Count }
& $bin do -C @(Clients)[-1].client app-window-close | Out-Null; Until "that one closes too" 1 { Count }
foreach ($i in 1..7) { & $bin do -C $main app-window-new | Out-Null }
Until "there are five beside the first at most" 6 { Count }
Picture "several"
& $bin do -C $main app-window-close | Out-Null; Start-Sleep 1
Is "the app stays while others are open" False $script:app.HasExited
Clients | Where-Object client -ne $main | ForEach-Object { & $bin do -C $_.client app-window-close | Out-Null }
$null = $script:app.WaitForExit(8000); Is "and ends with the last of them" True $script:app.HasExited
Is "without a fault" 0 $script:app.ExitCode

"-- the form"
Open @("60:key:f5", "75:click:190,166", "95:click:958,202")
Until "a setting is changed by its button" "font-size = 14" { (Get-Content "$d\config" | Where-Object { $_ -match "^font-size" }) }
Picture "form"; Shut
"font-size = 13`nwindow-icons = on`ntab-bar = hover`nblock-headers = always`nactive-edge = on`nactive-edge-width = 4`nkey f6 = folder-recent`nkey f7 = block-aside`nkey f8 = split-right`nkey f9 [KeyS] = window-new" | Set-Content -Encoding ascii "$d\config"
& $bin config reload | Out-Null

"-- folders used lately"
Until "they are noted" True { @((& $bin api folder.recent | ConvertFrom-Json).folders) -contains "$d\two" }
$was = @((State).blocks | Where-Object folder -eq "$d\one").Count
Open @("60:key:f6", "110:type:one", "140:key:enter")
Until "a window opens in one of them" ($was + 1) { @((State).blocks | Where-Object folder -eq "$d\one").Count }
Shut

"-- a key by its place, where the keyboard's s is that of an American one"
$had = @((State).blocks).Count; Open @("60:key:f9", "110:key:s")
foreach ($i in 1..60) { if (@((State).blocks).Count -gt $had) { break }; Start-Sleep -Milliseconds 500 }
Until "it does what it is for" ($had + 1) { @((State).blocks).Count }
Shut

"-- links in a terminal"
$line = "rexcee://session/one " * 3
$link = ((& $bin new -n links -- powershell -NoProfile -Command "1..60 | % { '$line' }; Start-Sleep 600") | Out-String).Trim()
Until "the links are written" True { (& $bin capture -b $link | Out-String).Contains("rexcee://session/one") }
$links = @((State).sessions | Where-Object label -eq "links")[0].id
Open @("200:move:460,200", "300:click:460,200,2") "rexcee://session/links"
Until "the window shows them" $links { (Clients).session }
# The frames of such a window come slowly here: the click may be 20 seconds away.
foreach ($i in 1..40) { if ((Clients).session -eq $one) { break }; Start-Sleep -Milliseconds 500 }
Until "a click with Ctrl opens one" $one { (Clients).session }
Shut

"-- the background, and the bar that hides"
Open @("60:key:f8", "150:key:f7", "220:move:600,2")
Until "a block goes there" 1 { @((& $bin ls) | Select-String -SimpleMatch "in the background").Count }
Start-Sleep 6; Picture "bar"; Shut
$loose = ((& $bin ls) | Select-Object -Last 1).Trim().Split(" ")[0]
$null = & $bin bring $loose -s one
Until "it is brought back" 0 { @((& $bin ls) | Select-String -SimpleMatch "in the background").Count }

if ($ssh) {
    "-- files of a block of another computer"
    $near = $env:REXCEE_SOCKET; $env:FAR_SOCKET = "$d\far"; $env:FAR_PROGRAM = $bin; $env:REXCEE_SSH = $ssh
    "host far = me@far" | Add-Content -Encoding ascii "$d\config"
    & $bin server stop --forget | Out-Null; Start-Sleep 1
    function Far { $env:REXCEE_SOCKET = "$d\far"; & $bin @args; $env:REXCEE_SOCKET = $near }
    New-Item -ItemType Directory "$d\their" | Out-Null; "there" | Set-Content -Encoding ascii "$d\their\notes.txt"; "two" | Set-Content -Encoding ascii "$d\to send.txt"
    $null = & $bin new -n both; $b = & $bin split --on far -c "$d\their" -- cmd /k
    Start-Sleep 4
    & $bin send -b $b --enter 'cls & for /l %i in (1,1,60) do @echo .\notes.txt:3 .\notes.txt:3 .\notes.txt:3' | Out-Null; Start-Sleep 1
    $had = @((State).blocks).Count
    Open @("200:drop:900,500:$d\to send.txt", "600:move:850,300", "700:click:850,300,2")
    foreach ($i in 1..60) { if (@((State).blocks).Count -gt $had) { break }; Start-Sleep -Milliseconds 500 }
    Until "a click on a name there opens the file beside" ($had + 1) { @((State).blocks).Count }
    $view = (@((State).blocks).id | Measure-Object -Maximum).Maximum
    Until "with what is in it" True { (& $bin capture -b $view --trim | Out-String).Contains("there") }
    Until "a file that was dropped is there" 1 { @(Get-ChildItem -Recurse "$d\far.files", "$d\their" -ErrorAction SilentlyContinue | Where-Object { $_.Name -like "*to send.txt" -and $_.Length -eq 5 }).Count }
    Until "and its path is written" True { (& $bin capture -b $b --trim | Out-String).Contains("to send.txt") }
    Shut
    Far server stop --forget | Out-Null
}
& $bin server stop --forget | Out-Null; Start-Sleep 1
cmd /c "rmdir /s /q `"$d`""; Is "nothing is left" False (Test-Path $d)
exit $script:bad
