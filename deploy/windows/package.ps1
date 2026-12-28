# Packs RexCee's programs for the Microsoft Store, on Windows with its SDK. package.sh copies this folder and runs it there.
#   package.ps1 -Version 1.0.0 [-Register]
# The package is not signed: the Store does that with Microsoft's certificate, once it has approved it. -Register installs what was
# packed for this user, to try it; that needs Developer Mode. To remove it: Get-AppxPackage Marivil.RexCee | Remove-AppxPackage
param([Parameter(Mandatory)][string]$Version, [switch]$Register)
$ErrorActionPreference = 'Stop'
function Tool([string]$program, [string[]]$words) {
    $said = & $program @words
    if ($LASTEXITCODE -ne 0) { $said | Out-Host; throw "$program failed" }
}
if ($Version -notmatch '^[1-9]\d*\.\d+\.\d+$') { throw "The Store takes three numbers, the first of them above 0, and not '$Version'" }
$kit = Get-ChildItem "${env:ProgramFiles(x86)}\Windows Kits\10\bin\10.*\x64\makeappx.exe" -ErrorAction SilentlyContinue |
    Sort-Object { [version]$_.Directory.Parent.Name } | Select-Object -Last 1
if (-not $kit) { throw 'makeappx.exe is not there: the Windows SDK is missing' }

$layout = Join-Path $PSScriptRoot 'layout'
$bytes = [IO.File]::ReadAllBytes((Join-Path $layout 'rexcee_app.exe'))
$architecture = switch ([BitConverter]::ToUInt16($bytes, [BitConverter]::ToInt32($bytes, 0x3C) + 4)) {
    0x8664 { 'x64' } 0xAA64 { 'arm64' } default { throw 'rexcee_app.exe is for no processor that is known' }
}
$values = (Import-PowerShellDataFile (Join-Path $PSScriptRoot 'identity.psd1')) + @{ Version = "$Version.0"; Architecture = $architecture }
$manifest = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'AppxManifest.template.xml'))
foreach ($key in $values.Keys) { $manifest = $manifest.Replace("{{$key}}", [Security.SecurityElement]::Escape($values[$key])) }
$manifestPath = Join-Path $layout 'AppxManifest.xml'
[IO.File]::WriteAllText($manifestPath, $manifest)

# The index by which Windows finds the picture for a scale. Its usual form puts each scale in a package of its own; this is one.
$pri = Join-Path $kit.DirectoryName 'makepri.exe'
$config = Join-Path $PSScriptRoot 'priconfig.xml'
Tool $pri @('createconfig', '/cf', $config, '/dq', 'en-US', '/o')
$xml = New-Object Xml.XmlDocument
$xml.Load($config)
$split = $xml.SelectSingleNode('/resources/packaging')
if ($split) { [void]$split.ParentNode.RemoveChild($split); $xml.Save($config) }
Tool $pri @('new', '/pr', $layout, '/cf', $config, '/mn', $manifestPath, '/of', (Join-Path $layout 'resources.pri'), '/o')

$package = Join-Path $PSScriptRoot "RexCee-$Version-windows-$architecture.msix"
Tool $kit.FullName @('pack', '/d', $layout, '/p', $package, '/o')
if ($Register) { Add-AppxPackage -Register $manifestPath -ForceApplicationShutdown }
$package
