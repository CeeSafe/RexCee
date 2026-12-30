# On Windows, with nothing on the screen: questions of scripts, the menus by a secondary click, longer texts, the session used last, and
# programs that say how they start again. What ask.sh, menus.sh, sessions.sh and cli/tests/comeback.sh try elsewhere:
#   powershell -ExecutionPolicy Bypass -File parts.ps1 FOLDER [PART]       FOLDER has rexcee.exe and rexcee_app.exe
# PART is one of ask, menus, texts, sessions and comeback. The server and the configuration are its own, in a temporary folder.
param([string]$programs, [string]$part = "")
$bin = Join-Path $programs "rexcee.exe"; $exe = Join-Path $programs "rexcee_app.exe"
$d = Join-Path $env:TEMP ("rexcee-parts-" + $PID); New-Item -ItemType Directory $d | Out-Null
$env:REXCEE_SOCKET = "$d\near"; $env:REXCEE_CONFIG = "$d\config"; $env:OSC7577_TOKEN = "token-of-another-terminal"
Remove-Item Env:REXCEE_BLOCK -ErrorAction SilentlyContinue
$script:bad = 0; $script:app = $null
function Is($what, $want, $got) {
    if ("$want" -ceq "$got") { "ok   $what" } else { "FAIL $what`: wanted '$want', got '$got'"; $script:bad++ }
}
function Until($what, $want, $test) {
    foreach ($i in 1..100) { if ("$(& $test)" -ceq "$want") { break }; Start-Sleep -Milliseconds 200 }
    Is $what $want (& $test)
}
function Part($name) { if ($part -and $part -ne $name) { return $false }; Write-Host "-- $name"; $true }
function State { & $bin api state.get | ConvertFrom-Json }
function Clients { & $bin api client.list | ConvertFrom-Json | ForEach-Object { $_ } }
function Config($text) { [IO.File]::WriteAllText("$d\config", $text) }
function Open($steps) {
    $s = "0:resize:1100,720;0:scale:1;0:focus:1"
    foreach ($f in 1..6000) {
        $s += ";${f}:scale:" + $(if ($f % 2) { "1.00005" } else { "1" })
        foreach ($one in $steps) { if ($one.StartsWith("${f}:")) { $s += ";$one" } }
    }
    [IO.File]::WriteAllText("$d\script", $s); $env:CEESAFE_WINDOW_SCRIPT = "$d\script"
    $script:app = Start-Process $exe -PassThru
    foreach ($i in 1..100) { if (@(Clients).Count -gt 0) { break }; Start-Sleep -Milliseconds 100 }
}
function Shut { if ($script:app -and -not $script:app.HasExited) { $script:app.Kill(); $null = $script:app.WaitForExit(5000) }; $script:app = $null }
function Stop-Server($words) {
    $process = (& $bin server status 2>$null | ConvertFrom-Json).process
    $null = & $bin server stop @words 2>$null
    foreach ($i in 1..60) { if (-not $process -or -not (Get-Process -Id $process -ErrorAction SilentlyContinue)) { break }; Start-Sleep -Milliseconds 100 }
}
# The blocks of a window's layout, from the left.
function Leaves($at) { if ($at.block) { "b$($at.block)" } elseif ($at) { Leaves $at.before; Leaves $at.after } }
# Sessions with their windows and blocks: one(w3:b1) two(w6:b4)
function Tree {
    @((State).sessions | ForEach-Object {
        $windows = @($_.windows | ForEach-Object { "w$($_.id):" + (@(Leaves $_.layout) -join ",") }) -join " "
        "$($_.label)($windows)" }) -join " "
}
function Fresh { Shut; Stop-Server @("--forget"); foreach ($name in "one", "two", "three") { $null = & $bin new -n $name } }
function Menu($place, $from = 120) { "${from}:down:1,$place"; "$($from + 2):up:1,$place" }
function Downs($from, $count) { for ($i = 0; $i -lt $count; $i++) { "$($from + 6 * $i):key:down" }; "$($from + 6 * $count):key:enter" }
function Shows($block, $text) { @(& $bin capture -b $block --trim | Where-Object { $_.StartsWith($text) }).Count }

try {
if (Part "ask") {
    Config "ask-before-closing = never`ncommand branch `"New Branch`"`n  let made = call client.ask title: `"New branch`", value: `"feature/`"`n  if made.answer`n    return `"made `" + made.answer`n  end`n  return made.why`nend`n"
    $null = & $bin new -n here
    # Asks WHAT WANTED STEPS WORDS: the lines of the answer with | between, and the status.
    function Asks($what, $want, $steps, $words, $from) {
        Open $steps
        $said = if ($from) { $from | & $bin @words 2>$null } else { & $bin @words 2>$null }
        $code = $LASTEXITCODE; Shut; Is $what $want ((@($said) + "=$code") -join "|")
    }
    $fruit = @("ask", "Fruit", "apple", "banana", "cherry")
    $null = & $bin ask What 2>$null; Is "without a window there is an error" 1 $LASTEXITCODE
    Asks "a text" "main|=0" @("200:type:main", "230:key:enter") @("ask", "Which branch?")
    Asks "a text that is there to begin with" "feature/x|=0" @("200:type:x", "230:key:enter") @("ask", "--value", "feature/", "Which branch?")
    Asks "Escape gives none" "=1" @("200:key:escape") @("ask", "Which branch?")
    Asks "one of a list" "banana|=0" @("200:key:down", "230:key:enter") $fruit
    Asks "a click takes one too" "banana|=0" @("200:click:550,195") $fruit
    Asks "several" "apple|cherry|=0" @("200:key:enter", "215:key:down", "230:key:down", "245:key:enter", "260:key:down", "275:key:enter") (@("ask", "--several") + $fruit[1..4])
    Asks "a text that is no item" "kiwi|=0" @("200:type:kiwi", "230:key:enter") (@("ask", "--other") + $fruit[1..4])
    Asks "items from the input" "2|=0" @("200:type:two", "230:key:enter") @("ask", "Number", "-") @("1`tone`tx", "2`ttwo")
    Asks "nothing in time" "=124" @() @("ask", "--for", "1s", "Too late?")
    Asks "a command of the configuration asks" "made feature/y|=0" @("200:type:y", "230:key:enter") @("do", "branch")
    Asks "and hears that there is no answer" "dismissed|=0" @("200:key:escape") @("do", "branch")
}

if (Part "menus") {
    Config "ask-before-closing = never`n"
    Fresh; Is "what there is" "one(w3:b1) two(w6:b4) three(w9:b7)" (Tree)
    Open (@(Menu "60,110") + @(Downs 130 4)); Until "a window's blocks go into the one that shows" "one(w3:b1,b4) three(w9:b7)" { Tree }
    Fresh; Open (@(Menu "60,110") + @(Downs 130 5) + @(Downs 200 2)); Until "a window goes to another session" "one(w3:b1) three(w9:b7 w6:b4)" { Tree }
    Fresh; Open (@(Menu "60,110") + @(Downs 130 1)); Until "a window is marked as unread" 1 { @((State).blocks | Where-Object unread).Count }
    Fresh; Open (@(Menu "60,110") + @(Downs 130 2)); Until "a window is muted" 1 { @((State).sessions.windows | Where-Object muted).Count }
    Fresh; Open (@(Menu "60,110") + @(Downs 130 3) + @("200:type:logs", "220:key:enter")); Until "a window is renamed" "logs" { (State).sessions[1].windows[0].label }
    Fresh; Open (@(Menu "60,110") + @("130:key:up", "140:key:enter")); Until "a window closes, by the arrow up" "one(w3:b1) three(w9:b7)" { Tree }
    Fresh; Open (@(Menu "60,80") + @(Downs 130 2) + @("200:type:work", "220:key:enter")); Until "a session is renamed" "one(w3:b1) work(w6:b4) three(w9:b7)" { Tree }
    Fresh; Open (@(Menu "60,80") + @(Downs 130 4)); Until "and goes up" "two(w6:b4) one(w3:b1) three(w9:b7)" { Tree }
    Fresh; Open (@(Menu "600,300") + @(Downs 130 5)); Until "a block is split by its menu" 2 { @(Leaves (State).sessions[0].windows[0].layout).Count }
    Fresh; Start-Sleep 2; Open (@(Menu "60,110") + @("140:key:escape", "160:type:echo still-`$(40+2)", "190:key:enter"))
    Until "after Escape the terminal has the keys" 1 { Shows b1 "still-42" }
}

if (Part "texts") {
    Config "ask-before-closing = never`nkey f6 = write`n"
    Fresh; Start-Sleep 2; Open @("120:key:f6", "140:type:echo one-`$(40+2)", "190:key:enter"); Until "a text is written and sent with Return" 1 { Shows b1 "one-42" }
    Config "ask-before-closing = never`nkey f6 = write`nwrite-sends = command-return`n"
    Fresh; Start-Sleep 2; Open @("120:key:f6", "140:type:echo two-`$(40+2)", "190:key:enter", "200:type:echo three-`$(40+3)", "280:click:1060,690")
    Until "one of two lines with the button" 1 { Shows b1 "two-42" }; Until "both of them" 1 { Shows b1 "three-43" }
    [IO.File]::WriteAllText("$d\note", "dropped`r`n")
    Fresh; Start-Sleep 2; Open @("120:key:f6", "140:type:cat ", "190:drop:600,600:$d\note", "240:click:1060,690")
    Until "a file that is dropped goes into the text" 1 { Shows b1 "dropped" }
}

if (Part "sessions") {
    Config "ask-before-closing = never`n"
    Fresh; $null = & $bin new -n four
    function Shown { $s = (State).sessions; $at = @(Clients)[0].session; ($s | Where-Object id -eq $at).label }
    function Does($name) { $null = & $bin do $name }
    Open @(); Until "without a last one it begins with the first" one { Shown }
    Does session-next; Until "the next one shows" two { Shown }
    Does session-before; Until "and the one before" one { Shown }
    Does session-before; Until "round to the last" four { Shown }
    Does session-last; Until "the last used one" one { Shown }
    Does session-last; Until "and back again" four { Shown }
    Does session-close; Until "after one closes the last used one shows" one { Shown }
    Does session-next; Until "another shows" two { Shown }
    Shut; Open @(); Until "a new window begins with what showed last" two { Shown }
    Shut; Stop-Server @(); Open @(); Until "also after the server began anew" two { Shown }
    $null = & $bin api window.create "{\`"session\`":$(((State).sessions | Where-Object label -eq three).id)}"
    $three = (State).sessions | Where-Object label -eq three; Is "three has two windows" 2 @($three.windows).Count
    $first = $three.windows[0]; $second = $three.windows[1].id
    # Quotes within a word are lost on their way to a program in PowerShell 5, unless each has a \ before it.
    function Focus($window) { $null = & $bin api window.focus "{\`"window\`":$window}" }
    function Active { ((State).sessions | Where-Object label -eq three).active }
    Focus $first.id; Until "the first window of three is active" $first.id { Active }
    $block = (Leaves $three.windows[1].layout).Substring(1)
    $null = & $bin api block.report "{\`"block\`":$block,\`"state\`":\`"blocked\`"}"
    Does session-next; Until "three shows" three { Shown }; Until "with the window that waits" $second { Active }
}

if (Part "comeback") {
    Config "ask-before-closing = never`n"
    Shut; Stop-Server @("--forget"); New-Item -ItemType Directory "$d\place" | Out-Null
    # A program that reports how it starts again, with a word that a shell would run something of.
    [IO.File]::WriteAllText("$d\prog.ps1", @'
param([string]$word, [string]$token = $env:OSC7577_TOKEN)
$d = $PSScriptRoot; [IO.File]::AppendAllText("$d\began", "began in $((Get-Location).Path) with $word`n")
function B($text) { [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($text)) }
function Tell($keys) {
    $time = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds(); $body = "pid=${PID}:time=${time}:$keys"
    $sum = [Security.Cryptography.SHA256]::Create().ComputeHash([Text.Encoding]::UTF8.GetBytes("${body}:$token"))
    [Console]::Write("$([char]27)]7577;${body}:mac=$(-join ($sum | ForEach-Object { $_.ToString('x2') }))$([char]27)\")
}
$again = "it's; New-Item '$d\bad' & echo > `"$d\bad`" `$(New-Item '$d\bad')"
$words = @("$PSHOME\powershell.exe", "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", "$d\prog.ps1", $again)
Tell ("cwd=$(B "$d\place"):argv=" + (@($words | ForEach-Object { B $_ }) -join ","))
"ready"; $line = [Console]::ReadLine(); "read $line"
if ($line -eq "clear") { Tell "clear=1" }
"then"; Start-Sleep 70
'@)
    $run = "powershell -NoProfile -ExecutionPolicy Bypass -File '$d\prog.ps1'"
    function Began { if (Test-Path "$d\began") { [IO.File]::ReadAllText("$d\began").Trim() } }
    function Begin-Program($name, $words) { $null = & $bin new -n $name; Start-Sleep 2; $null = & $bin send -s $name --enter "$run $words"; $null = & $bin wait -s $name --text ready --for 20s; Start-Sleep 1 }
    function Kept($name) { (& $bin resume -s $name 2>$null) -join " " }
    function Restart { Remove-Item "$d\began" -ErrorAction SilentlyContinue; Stop-Server @(); $null = & $bin ls; $null = & $bin wait -s back --text "rexcee.* again" --for 20s; Start-Sleep 3 }
    Begin-Program back first
    Is "a program reports its command" True (Kept back).Contains("prog.ps1")
    Begin-Program other "x wrong-token-of-22-letters"; Is "without the token nothing counts" "" (Kept other)
    Begin-Program clear; $null = & $bin send -s clear --enter clear; $null = & $bin wait -s clear --text then --for 10s; Start-Sleep 1
    Is "a program takes it back" "" (Kept clear)
    foreach ($name in "other", "clear") { $null = & $bin close $name }
    Restart; $shown = (& $bin capture -s back) -join ""
    Is "after a restart the user sees the command" True $shown.Contains("Enter starts again")
    Is "and it does not run by itself" "" (Began)
    $null = & $bin send-key -s back enter
    $words = "it's; New-Item '$d\bad' & echo > `"$d\bad`" `$(New-Item '$d\bad')"
    Until "Enter starts it, in its folder, with its words" "began in $d\place with $words" { Began }
    Is "no shell has read them" False (Test-Path "$d\bad")
    Config "ask-before-closing = never`nresume-programs = never`n"; $null = & $bin config reload; Restart
    Is "with never it is not told" "" (Kept back)
}
} catch { "FAIL the script: $_"; $script:bad++ } finally {
    Shut; Stop-Server @("--forget"); Start-Sleep 1; Remove-Item $d -Recurse -Force -ErrorAction SilentlyContinue
}
exit $script:bad
