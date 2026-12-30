# What an administrator fixes for all users, on Windows. It needs an administrator's rights and writes HKLM\SOFTWARE\Policies\RexCee,
# which must not be there before and is gone afterwards:
#   powershell -ExecutionPolicy Bypass -File fixed.ps1 FOLDER       the folder that has rexcee.exe
param([string]$programs)
$bin = Join-Path $programs "rexcee.exe"; $key = "HKLM:\SOFTWARE\Policies\RexCee"
if (Test-Path $key) { "skipped: this computer has rules already"; exit 2 }
$d = Join-Path $env:TEMP ("rexcee-fixed-" + $PID); New-Item -ItemType Directory $d | Out-Null
$env:REXCEE_SOCKET = "$d\near"; $env:REXCEE_CONFIG = "$d\config"
Remove-Item Env:REXCEE_BLOCK -ErrorAction SilentlyContinue
$script:bad = 0
function Is($what, $want, $got) {
    if ("$want" -eq "$got") { "ok   $what" } else { "FAIL $what`: wanted '$want', got '$got'"; $script:bad++ }
}
function Rx { $out = & $bin @args 2>&1 | Out-String; $script:code = $LASTEXITCODE; $out }
function Says($words) { $out = Rx @args; $out.Contains($words) }
function Rule($kind, $value) { New-ItemProperty $key -Name Fixed -PropertyType $kind -Value $value -Force | Out-Null }
[IO.File]::WriteAllText("$d\config", "clipboard-write = on`nhost there = me@nowhere.invalid`n")
try {
    Is "without rules nothing is fixed" True (Says "nothing is fixed" config fixed)
    New-Item $key | Out-Null
    Is "nor by a key without the value" True (Says "nothing is fixed" config fixed)
    Rule String "managed-by = Example Corp`nclipboard-write = off`nremote = off"
    $told = Rx config fixed
    Is "rules are told" "0 True True" "$script:code $($told.Contains('fixed by Example Corp')) $($told.Contains('clipboard-write = off'))"
    Is "a host is not reached" True (Says "turned off by Example Corp" ls --host there)
    Is "nor reaches one in" True (Says "turned off by Example Corp" pipe)
    Is "the server here works" 0 $(Rx new -n mine | Out-Null; $script:code)
    Rule MultiString @("managed-by = Example Corp", "pairing = off", "clipboard-read = never")
    $told = Rx config fixed
    Is "a value of several lines" "0 True True" "$script:code $($told.Contains('pairing: off')) $($told.Contains('clipboard-read = never'))"
    Is "it leaves the hosts" True (Says "there" hosts)
    Rule String "clipboard-write = perhaps"
    Is "a wrong value turns all off" True (Says "other computers were turned off" ls --host there)
    Rule DWord 1
    Is "as does what is no text" "True 1" "$(Says 'cannot be read as text' config fixed) $script:code"
} finally {
    Rx server stop --forget | Out-Null
    Remove-Item $key -Recurse -Force -ErrorAction SilentlyContinue
    Remove-Item $d -Recurse -Force -ErrorAction SilentlyContinue
}
Is "the rules are gone" False (Test-Path $key)
exit $script:bad
