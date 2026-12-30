# Whether install.ps1 installs and updates RexCee on Windows, and nothing that is not right. It installs for real and removes it again,
# so it is for a computer where RexCee is not installed:
#   powershell -ExecutionPolicy Bypass -File install.ps1 SCRIPT FOLDER    the folder has SHA256SUMS and RexCee-Setup-VERSION.exe
param([string]$script, [string]$files)
$ProgressPreference = 'SilentlyContinue'
$list = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\RexCee'
if ((Test-Path $list) -or (Test-Path "$env:LOCALAPPDATA\Programs\RexCee")) { 'RexCee is installed here: remove it first'; exit 2 }
$work = Join-Path $env:TEMP "rexcee-it-$PID"; $release = "$work\release"; $dir = "$work\my apps\RexCee"
New-Item -ItemType Directory $release, "$work\my apps" | Out-Null; Copy-Item "$files\*" $release
$text = Get-Content -Raw $script
$setup = (Get-Item "$release\RexCee-Setup-*.exe").Name; $wanted = $setup -replace '^RexCee-Setup-|\.exe$', ''
$port = 18000 + $PID % 1000
# Gives out the folder's files, to this computer alone.
$server = Start-Job -ArgumentList $release, $port {
    param($folder, $port)
    $web = New-Object Net.HttpListener; $web.Prefixes.Add("http://localhost:$port/"); $web.Start()
    while ($true) {
        $call = $web.GetContext(); $path = Join-Path $folder (Split-Path -Leaf $call.Request.Url.LocalPath)
        if (Test-Path $path) { $bytes = [IO.File]::ReadAllBytes($path); $call.Response.OutputStream.Write($bytes, 0, $bytes.Length) }
        else { $call.Response.StatusCode = 404 }
        $call.Response.Close()
    }
}
$script:bad = 0
function Is($what, $want, $got) {
    if ("$want" -eq "$got") { "ok   $what" } else { "FAIL $what`: wanted '$want', got '$got'"; $script:bad++ }
}
function UserPath { "$([Microsoft.Win32.Registry]::CurrentUser.OpenSubKey('Environment').GetValue('Path', '', 'DoNotExpandEnvironmentNames'))" }
# As it is meant to be used; what it said, or what went wrong.
function Install { try { ($text | Invoke-Expression) 6>&1 | Out-String } catch { "went wrong: $_" } }
# The user's keys around Explorer's menu, and how many values each has.
$around = 'HKCU:\Software\Classes\Directory', 'HKCU:\Software\Classes\Drive'
function Keys { ($around | Where-Object { Test-Path $_ } | ForEach-Object { Get-Item $_; Get-ChildItem -Recurse $_ } | ForEach-Object { "$($_.Name) $($_.ValueCount)" }) -join "`n" }
$menus = Keys
# What another program might have there: a key that has a value and nothing else.
$other = 'HKCU:\Software\Classes\Drive\shell'; $lent = -not (Test-Path 'HKCU:\Software\Classes\Drive')
if ($lent) { New-Item -Force $other -Value theirs | Out-Null }
$before = UserPath; $path = $env:Path
$env:REXCEE_VERSION = $null; $env:REXCEE_DOWNLOAD_BASE = "http://localhost:$port"; $env:REXCEE_INSTALL = $dir
$env:REXCEE_SOCKET = "$work\s"; $env:REXCEE_CONFIG = "$work\config"
try {
    Start-Sleep 2
    $said = Install
    Is 'it installs, into a folder with a space' True (Test-Path "$dir\rexcee_app.exe")
    Is 'and says where' True $said.Contains("RexCee $wanted is in $dir")
    Is 'the command works in the same window' True "$(rexcee --version)".Contains($wanted)
    Is 'nothing of the script stays in the window' False (Test-Path variable:sums)
    Is 'nor does it change how that takes errors' Continue $ErrorActionPreference
    & "$dir\rexcee.exe" new -n stays | Out-Null
    $said = Install
    Is 'once more updates it' True $said.Contains('is in')
    Is 'and tells that the old one still runs' True $said.Contains('still is')
    Is 'with its session' 1 @(& "$dir\rexcee.exe" ls | Select-String stays).Count
    [IO.File]::AppendAllText("$release\$setup", 'x')
    Is 'a file that was changed is not run' True (Install).Contains('nothing was installed')
    Set-Content "$release\SHA256SUMS" 'nothing'
    Is 'a release without one for Windows says so' True (Install).Contains('has no RexCee for Windows')
    Remove-Item "$release\SHA256SUMS"
    Is 'a release without a list installs nothing' True (Install).Contains('went wrong')
    Copy-Item "$files\*" $release -Force; $env:REXCEE_INSTALL = "$work\another"
    Is 'what the installer refuses is told' True (Install).Contains('Remove it there first')
    Is 'no folder for the work is left' 0 @(Get-ChildItem "$env:TEMP\rexcee-install-*").Count
}
finally {
    if (Test-Path $list) { Start-Process "$dir\uninstall.exe" '--uninstall --quiet' -Wait }
    Stop-Job $server; Remove-Job $server -Force
}
Is 'it can be removed' False (Test-Path $list)
if ($lent) {
    Is 'what another program has in the menu stays' theirs (Get-Item $other).GetValue('')
    Remove-Item -Recurse 'HKCU:\Software\Classes\Drive'
}
Is 'the menu is as before, without empty keys' $menus (Keys)
Is 'the Path is as before' $before.TrimEnd(';') (UserPath).TrimEnd(';')
$env:Path = $path
Start-Sleep 5; Remove-Item -Recurse -Force $work -ErrorAction SilentlyContinue
Is 'and nothing is left' False (Test-Path $work)
exit $script:bad
