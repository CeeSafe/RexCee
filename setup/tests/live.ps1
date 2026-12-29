# The installer on Windows, for real: it installs RexCee for this user, updates it while it runs, and removes it again. So it
# is for a computer where RexCee is not installed, and none of its servers runs.
#   powershell -ExecutionPolicy Bypass -File live.ps1 path\to\RexCee-Setup.exe
param([string]$setup)
$dir = "$env:LOCALAPPDATA\Programs\RexCee"
$list = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\RexCee'
$link = "$env:APPDATA\Microsoft\Windows\Start Menu\Programs\RexCee.lnk"
$rexcee = "$dir\rexcee.exe"
if ((Test-Path $list) -or (Test-Path $dir)) { 'RexCee is installed here: remove it first'; exit 2 }
Remove-Item Env:REXCEE_BLOCK -ErrorAction SilentlyContinue
$env:REXCEE_SOCKET = Join-Path $env:TEMP ("rexcee-setup-" + $PID + ".sock")
$script:bad = 0
function Is($what, $want, $got) {
    if ("$want" -eq "$got") { "ok   $what" } else { "FAIL $what`: wanted '$want', got '$got'"; $script:bad++ }
}
function UserPath {
    $key = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey('Environment')
    "$($key.GetValue('Path', '', 'DoNotExpandEnvironmentNames'))"
}
function Run($program, $words) { (Start-Process $program -ArgumentList $words -Wait -PassThru).ExitCode }
$before = UserPath

Is 'other words are refused quietly' 2 (Run $setup '--quiet --to nowhere --quiet')
Is 'it installs' 0 (Run $setup '--quiet')
Is 'with its files' 'LICENSES.txt rexcee.exe rexcee_app.exe rexcee_tray.exe uninstall.exe' ((Get-ChildItem $dir | Sort-Object Name).Name -join ' ')
Is 'the command runs' 0 $(& $rexcee --version | Out-Null; $LASTEXITCODE)
Is 'the Start menu has it' "$dir\rexcee_app.exe" (New-Object -ComObject WScript.Shell).CreateShortcut($link).TargetPath
Is 'so has the Path' 1 @((UserPath).Split(';') | Where-Object { $_ -eq $dir }).Count
Is 'the list of programs' $dir (Get-ItemProperty $list).InstallLocation
Is 'addresses open with it' "`"$dir\rexcee_app.exe`" --address `"%1`"" (Get-Item 'HKCU:\Software\Classes\rexcee\shell\open\command').GetValue('')
& $rexcee new -n stays | Out-Null
$server = (& $rexcee server status | ConvertFrom-Json).process
Is 'it updates while a server runs' 0 (Run $setup '--quiet')
Is 'which goes on' $server (& $rexcee server status | ConvertFrom-Json).process
Is 'with its session' 1 @(& $rexcee ls | Select-String stays).Count
Is 'the one before was put aside' 1 @(Get-ChildItem "$dir\*.old-*").Count
Is 'the Path has it once still' 1 @((UserPath).Split(';') | Where-Object { $_ -eq $dir }).Count
Is 'not in two places' 1 (Run $setup "--quiet --to $env:TEMP\rexcee-other")
'mine' | Set-Content "$dir\notes.txt"
Is 'it is removed' 0 (Run "$dir\uninstall.exe" '--uninstall --quiet')
Is 'the server ended' $null (Get-Process -Id $server -ErrorAction SilentlyContinue)
Is 'only the file of another is left' 'notes.txt' ((Get-ChildItem $dir).Name -join ' ')
Remove-Item -Recurse $dir
Is 'the Path is as before' $before.TrimEnd(';') (UserPath).TrimEnd(';')
Is 'the Start menu is without it' False (Test-Path $link)
Is 'and addresses open nothing' False (Test-Path 'HKCU:\Software\Classes\rexcee')
Is 'and the list' False (Test-Path $list)
Start-Sleep 5
Is 'the uninstaller removed itself' 0 @(Get-ChildItem "$env:TEMP\rexcee uninstall *.exe").Count
exit $script:bad
