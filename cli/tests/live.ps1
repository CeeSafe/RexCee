# The command line and the server on Windows, with real programs, at a socket of their own:
#   powershell -ExecutionPolicy Bypass -File live.ps1 path\to\rexcee.exe [path\to\ssh.exe]
# The second one stands for ssh: it runs `$env:FAR_PROGRAM pipe` with $env:FAR_SOCKET as its REXCEE_SOCKET. Without it that part is left out.
param([string]$bin, [string]$ssh)
$env:REXCEE_SOCKET = Join-Path $env:TEMP ("rexcee-live-" + $PID + ".sock")
$env:REXCEE_CONFIG = Join-Path $env:TEMP ("rexcee-live-" + $PID + ".config")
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
$late = & $bin run -s work -n late --no-focus --keep-open -- cmd /c 'ping -n 2 127.0.0.1 >nul & echo rea^dy & ping -n 60 127.0.0.1 >nul'
& $bin wait -b $late --text ready --for 10s | Out-Null; Is 'a text is waited for' 0 $LASTEXITCODE
& $bin wait -b $late --text never --for 300ms | Out-Null; Is 'but not for ever' 124 $LASTEXITCODE
& $bin wait -b $late --quiet 500ms --for 10s | Out-Null; Is 'quiet is waited for' 0 $LASTEXITCODE
& $bin close $late --undoable | Out-Null
Is 'undo brings it back' $late (& $bin undo)
Until 'with what it wrote' { (& $bin capture -b $late --trim) -match 'ready' }
& $bin float -b $late --area 10,10,50,50 -- cmd | Out-Null
Until 'a block floats' { (& $bin ls) -match 'floating' }
$rang = & $bin run -s work -n rang --no-focus --keep-open -- powershell -NoProfile -Command 'Start-Sleep 3; [Console]::Write([char]7); Start-Sleep 60'
Until 'a bell out of sight is told' { (& $bin ls) -match 'wants you' }
Is 'a configuration is written' $env:REXCEE_CONFIG (& $bin config init)
& $bin config check | Out-Null; Is 'which is right' 0 $LASTEXITCODE
& $bin config init 2>$null | Out-Null; Is 'and is not written over' 1 $LASTEXITCODE
Set-Content $env:REXCEE_CONFIG 'key x = find'
& $bin config check | Out-Null; Is 'a mistake is told' 1 $LASTEXITCODE
Set-Content $env:REXCEE_CONFIG "shell = $env:SystemRoot\System32\cmd.exe"
& $bin config reload | Out-Null; Is 'it is read again' 0 $LASTEXITCODE
$other = & $bin run -s work --no-focus
Until 'a new block has the shell' { (& $bin capture -b $other --trim) -match 'Microsoft Windows' }
Set-Alias rexcee $bin
& $bin completion powershell | Out-String | Invoke-Expression
$offers = (TabExpansion2 'rexcee.exe split --w' 20).CompletionMatches
Is 'PowerShell completes' '--window --way --wait' "$($offers.CompletionText)"
& $bin server run 2>$null | Out-Null; Is 'no second server' 1 $LASTEXITCODE
& $bin run -n vars --no-focus --keep-open --env GREET=hello --wait -- cmd /c "echo [%GREET%]" | Out-Null
Is "variables are handed on" $true ((& $bin capture -w vars --trim) -join "`n").Contains("[hello]")
& $bin run -n bare --no-focus --keep-open --shell none --wait -- cmd /c "exit 5" | Out-Null; Is "a program needs no shell" 5 $LASTEXITCODE
& $bin place vars first; Is "a window goes to the first place" $true ((& $bin inspect vars) -join "`n").Contains("place      1")
Is "a capture is a page" $true ((& $bin capture -w vars --format html) -join "`n").Contains("<pre")
& $bin wait vars --for 200ms; Is "a window is waited for, but not for ever" 124 $LASTEXITCODE
$made = '[{"method":"session.create","params":{"name":"steps"}},{"method":"window.rename","params":{"window":"$1.window","name":"made"}}]' | & $bin api -
Is "steps are done in one call" 0 $LASTEXITCODE
& $bin close steps
Is "the log has what was started" $true ((& $bin server log) -join "`n").Contains("started")
$tells = & $bin run -s work -n tells --no-focus --keep-open -- powershell -NoProfile -Command '[Console]::Write([string][char]27 + '']7501;state=blocked:kind=auth'' + [char]7); Start-Sleep 60'
& $bin wait -b $tells --state blocked --for 20s; Is "a program tells that it waits" 0 $LASTEXITCODE
& $bin report -b $tells working "By hand" --progress 7; & $bin wait -b $tells --state working --for 5s
Is "and so does the command line" $true ((& $bin activity) -join "`n").Contains("By hand 7%")
& $bin mute $tells; Is "a muted window is not in the list" "" "$(& $bin activity)"
& $bin new -n lasting -c $env:TEMP -- powershell -NoProfile -NoExit -Command "Write-Output 'shown before'" | Out-Null
& $bin wait -s lasting --text "shown before" --for 20s; Is "it is shown" 0 $LASTEXITCODE
& $bin server stop | Out-Null
Until 'the server ended for a start' { & $bin server status 2>$null | Out-Null; $LASTEXITCODE -eq 1 }
Is "its sessions come back" $true ((& $bin ls) -join "`n").Contains("lasting")
& $bin wait -s lasting --text "Microsoft Windows" --for 20s | Out-Null; & $bin wait -s lasting --quiet 1s --for 20s | Out-Null
Is "with what they showed" $true ((& $bin capture -s lasting) -join "`n").Contains("shown before")
& $bin send -s lasting --enter 'set /a 6*7'; & $bin wait -s lasting --text "42" --for 20s; Is "and a new shell" 0 $LASTEXITCODE
Start-Sleep 3
Stop-Process -Force -Id ((& $bin server status | ConvertFrom-Json).process); Start-Sleep 1
Is "also after a crash" $true ((& $bin ls) -join "`n").Contains("lasting")
& $bin server stop --forget | Out-Null
Until 'the server ended and forgot' { & $bin server status 2>$null | Out-Null; $LASTEXITCODE -eq 1 }
Is "nothing is left of them" $false (Test-Path "$env:REXCEE_SOCKET.kept")
@'
if system is "windows"
  let ends = 4
else
  let ends = 5
end
command tests "Run the Tests"
  let made = call window.create name: "tests", focus: false, command: ["cmd", "/c", "exit " + args.code], keep: true
  let over = call block.wait block: made.block
  return over.exit + ends
end
on start
  call session.create name: "from the start"
end
on block-ended
  if event.exit is 9
    call session.create name: "after nine"
  end
end
'@ | Set-Content -Encoding utf8 $env:REXCEE_CONFIG
& $bin config check | Out-Null; Is "a configuration with commands is right" 0 $LASTEXITCODE
& $bin new -n own | Out-Null
Until 'something is done as the server starts' { ((& $bin ls) -join "`n").Contains("from the start") }
Is "a command waits for a program and answers" "7" ((& $bin do -b own tests code=3) -join "`n")
& $bin run -s own -n nine --no-focus -- cmd /c "exit 9" | Out-Null
Until 'a program that ended has something done' { ((& $bin ls) -join "`n").Contains("after nine") }
Set-Content -Encoding ascii "$env:REXCEE_CONFIG.steps" "let n = 2`nreturn n * args.by"
Is "a file has steps" "42" ((& $bin do "$env:REXCEE_CONFIG.steps" by=21) -join "`n")
Remove-Item "$env:REXCEE_CONFIG.steps"
& $bin ls | Out-Null
# A program that listens, below another; 0 lets the system choose the port.
$listens = & $bin run -s own -n listens --no-focus -- cmd /c 'powershell -NoProfile -Command "$l = New-Object Net.Sockets.TcpListener([Net.IPAddress]::Loopback, 0); $l.Start(); Start-Sleep 60" & rem'
Until 'a port that a program listens on is found' { (& $bin ports) -match "$listens +powershell.exe +127.0.0.1$" }
Is 'with the programs that lead to it' 1 @((& $bin programs -b $listens) -match '^ *\d+ +powershell.exe +:\d+').Count
Is 'below the one that started it' 1 @((& $bin programs -b $listens) -match '^ *\d+  cmd.exe').Count
Is 'the diagnosis tells of the server' 1 @((& $bin diagnose) -match '^Server +\d').Count
Is 'and has no name' 0 @((& $bin diagnose) -match [regex]::Escape($env:USERNAME)).Count
$was = (& $bin server status | ConvertFrom-Json).process
& $bin server restart | Out-Null; Is 'the server starts anew' 0 $LASTEXITCODE
Is 'as another process' $true ((& $bin server status | ConvertFrom-Json).process -ne $was)
$was = (& $bin server status | ConvertFrom-Json).process
$shell = & $bin new -n again
Until 'a shell is there' { (& $bin capture -b $shell --trim) -match 'PS ' }
& $bin send -b $shell --enter "& '$bin' server restart" | Out-Null
Until 'from one of its own blocks too' { $now = (& $bin server status 2>$null | ConvertFrom-Json).process; $now -and $now -ne $was }
# A command that brings a program back.
$back = & $bin new -n back
& $bin resume -b $back -- echo it-is-back 2>$null | Out-Null; Is 'a command needs --stay here' 1 $LASTEXITCODE
& $bin resume --stay -b $back -- echo it-is-back 'two words' | Out-Null; Is 'and is taken with it' 0 $LASTEXITCODE
& $bin server restart | Out-Null
Until 'after a restart it stands at the prompt' { (& $bin capture -b $back --trim) -match 'echo it-is-back "two words"' }
Is 'and did not run' 0 @((& $bin capture -b $back --trim) -match '^it-is-back').Count
& $bin send-key -b $back enter | Out-Null
Until 'Enter runs it' { (& $bin capture -b $back --trim) -match '^two words' }
& $bin run --interactive -- cmd /c exit 2>$null | Out-Null; Is 'a program there has no shell with a setup' 1 $LASTEXITCODE
$heard = Join-Path $env:TEMP ("rexcee-heard-" + $PID)
$hears = Start-Process $bin -ArgumentList "events --named --json" -RedirectStandardOutput $heard -PassThru -WindowStyle Hidden; Start-Sleep 1
& $bin api client.tell '{\"what\":\"copied\",\"text\":\"some-words\"}' | Out-Null
Until 'who waits for it hears of what was copied' { (Get-Content $heard) -match '"some-words"' }
$hears.Kill(); $hears.WaitForExit(3000) | Out-Null; Start-Sleep -Milliseconds 300; Remove-Item $heard
$things = Join-Path $env:TEMP ("rexcee-things-" + $PID); mkdir "$things\deep" | Out-Null
[IO.File]::WriteAllText("$things\a.txt", "hello there`n"); [IO.File]::WriteAllText("$things\b.csv", "n,m`nx,1`n")
$null = & $bin new -n files; $list = & $bin run -s files -- $bin files $things
Until 'the list of files' { (& $bin capture -b $list --trim) -match 'deep/' }
$before = @((& $bin api state.get | ConvertFrom-Json).blocks).Count
& $bin send-key -b $list down enter | Out-Null
Until 'a file is shown beside it' { @((& $bin api state.get | ConvertFrom-Json).blocks).Count -eq $before + 1 }
$view = (@((& $bin api state.get | ConvertFrom-Json).blocks).id | Measure-Object -Maximum).Maximum
Until 'with its text' { (& $bin capture -b $view --trim) -match '^hello there' }
& $bin send-key -b $list down enter | Out-Null
Until 'and the next one there, as a table' { (& $bin capture -b $view --trim) -match '1 row' }
& $bin send -b $view q | Out-Null
Until 'q ends it' { @((& $bin api state.get | ConvertFrom-Json).blocks).Count -eq $before }
& $bin send -b $list ('r' + [char]0xE9) --enter | Out-Null
Until 'a file is renamed, with a letter beyond ASCII' { Test-Path ("$things\b.csv" + [char]0xE9) }
Is 'what it does can be asked' $things (@(& $bin act -b $list)[0])
& $bin act -b $list choose a.txt | Out-Null; & $bin act -b $list rename 'new name.txt' | Out-Null
Until 'and it does it by name' { Test-Path "$things\new name.txt" }
& $bin act -b $list quit | Out-Null
Until 'also to end' { -not ((& $bin ls) -match "$list ") }
$null = & $bin new -n opens; $view = & $bin run -s opens --open "$things\new name.txt"
Until 'a file is opened by its name' { (& $bin capture -b $view --trim) -match '^hello there' }
& $bin act -b $view quit | Out-Null
[IO.File]::AppendAllText($env:REXCEE_CONFIG, "`nopen .txt = cmd /k type {}`nfiles-key x = quit`n"); & $bin config reload | Out-Null
$view = & $bin run -s opens --open "$things\new name.txt"
Until 'a kind with a program of its own' { (& $bin capture -b $view --trim) -match '^hello there' }
Is 'which has nothing to do by name' 1 $(& $bin act -b $view 2>$null | Out-Null; $LASTEXITCODE)
& $bin close $view | Out-Null
$list = & $bin run -s opens --open $things
Until 'a folder opens as a list' { (& $bin capture -b $list --trim) -match 'deep/' }
& $bin send -b $list x | Out-Null
Until 'which ends with a key of the user''s own' { -not ((& $bin ls) -match "$list ") }
$place = ((& $bin api file.begin '{\"name\":\"sent.txt\"}') | ConvertFrom-Json).path
Is 'a file that is sent has a place' True (Test-Path $place)
cmd /c "rmdir /s /q `"$things`""
# A block of another computer, which is a second server here.
if ($ssh) {
$far = "$env:REXCEE_SOCKET-far"; $env:FAR_SOCKET = $far; $env:FAR_PROGRAM = $bin
[IO.File]::AppendAllText($env:REXCEE_CONFIG, "`nhost far = me@far`n"); & $bin config reload | Out-Null
$env:REXCEE_SSH = $ssh; & $bin server restart | Out-Null
function Far { $near = $env:REXCEE_SOCKET; $env:REXCEE_SOCKET = $far; & $bin @args; $env:REXCEE_SOCKET = $near }
$null = & $bin new -n away; $b = & $bin run -s away --on far
Until 'a shell of another computer is here' { (& $bin capture -b $b --trim) -match 'PS ' }
& $bin send -b $b --enter 'echo sum-$(6*7)' | Out-Null
Until 'which runs what is typed' { (& $bin capture -b $b --trim | Out-String) -match '(?m)^sum-42' }
Is 'it is there in no window' 1 @((Far ls) -match 'in the background').Count
& $bin run -s away --on far --wait -- cmd /c exit 7 | Out-Null; Is 'a status comes from there' 7 $LASTEXITCODE
& $bin server restart | Out-Null
Until 'after a restart it is there again' { (& $bin capture -b $b --trim | Out-String) -match '(?m)^sum-42' }
& $bin close $b | Out-Null
Until 'closed here it ends there' { @((Far ls) -match 'in the background').Count -eq 0 }
Far server stop --forget | Out-Null
}
$null = & $bin new -n shells --shell cmd.exe
Until 'a block with another shell' { (& $bin capture -s shells --trim | Out-String) -match '(?m)^[A-Z]:\\.*>' }
& $bin server restart | Out-Null
& $bin send -s shells --enter 'echo is-%OS%' | Out-Null
Until 'has it again after a restart' { (& $bin capture -s shells --trim | Out-String) -match '(?m)^is-Windows_NT' }
& $bin server stop | Out-Null
Until 'the server ended' { & $bin server status 2>$null | Out-Null; $LASTEXITCODE -eq 1 }
Remove-Item $env:REXCEE_CONFIG -ErrorAction SilentlyContinue
# PowerShell itself stumbles over a socket's file.
cmd /c "del /q `"$env:REXCEE_SOCKET*`" 2>nul & for /d %i in (`"$env:REXCEE_SOCKET*`") do @rmdir /s /q `"%i`"" | Out-Null
if ($script:bad) { "$($script:bad) failed"; exit 1 }
