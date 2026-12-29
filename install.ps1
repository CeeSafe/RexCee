# Installs RexCee, or updates it, from its releases on GitHub (https://github.com/CeeSafe/RexCee/releases):
#
#   irm https://raw.githubusercontent.com/CeeSafe/RexCee/main/install.ps1 | iex
#
# It fetches RexCee-Setup.exe, compares it with the release's SHA256SUMS and runs it. That is for the user alone and needs no
# administrator: RexCee in the Start menu, the command `rexcee` in the Path, and an entry in the list of programs, which removes it.
#
#   $env:REXCEE_VERSION = "1.5.0"     that version and not the latest
#   $env:REXCEE_INSTALL = "C:\..."    another folder than %LOCALAPPDATA%\Programs\RexCee
#
# A RexCee that runs goes on.

# In a block of its own, so that nothing of it stays in the window that it is run in.
& {
    $ErrorActionPreference = "Stop"
    # Windows PowerShell draws its progress so slowly that the download takes many times as long.
    $ProgressPreference = "SilentlyContinue"
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12

    # Windows on ARM runs programs for x64 since Windows 11.
    if (-not [Environment]::Is64BitOperatingSystem) { throw "RexCee install: RexCee needs 64-bit Windows" }

    $releases = "https://github.com/CeeSafe/RexCee/releases"
    $version = "$env:REXCEE_VERSION" -replace "^v", ""
    # REXCEE_DOWNLOAD_BASE, the address of a folder with a release's files, is for tests.
    $base = if ($env:REXCEE_DOWNLOAD_BASE) { $env:REXCEE_DOWNLOAD_BASE }
        elseif ($version) { "$releases/download/v$version" }
        else { "$releases/latest/download" }

    $work = Join-Path ([IO.Path]::GetTempPath()) ("rexcee-install-" + [Guid]::NewGuid())
    New-Item -ItemType Directory -Path $work | Out-Null
    try {
        $sums = Join-Path $work "SHA256SUMS"
        Invoke-WebRequest -UseBasicParsing "$base/SHA256SUMS" -OutFile $sums
        # The file's name has the version in it, so the list tells which one the latest is.
        $line = Get-Content $sums | Where-Object { $_ -match "^[0-9a-f]{64}  RexCee-Setup-[0-9.]+\.exe$" } | Select-Object -First 1
        if (-not $line) { throw "RexCee install: this release has no RexCee for Windows" }
        $expected, $file = $line -split "  "
        $version = $file -replace "^RexCee-Setup-|\.exe$", ""
        # Not from `latest`, which may be another one by now.
        if (-not $env:REXCEE_DOWNLOAD_BASE) { $base = "$releases/download/v$version" }

        Write-Host "RexCee install: downloading $file"
        $setup = Join-Path $work $file
        Invoke-WebRequest -UseBasicParsing "$base/$file" -OutFile $setup
        if ((Get-FileHash -Algorithm SHA256 $setup).Hash -ne $expected) {
            throw "RexCee install: $file is not what SHA256SUMS says; nothing was installed"
        }

        $words = @("--quiet")
        if ($env:REXCEE_INSTALL) { $words += @("--to", "`"$env:REXCEE_INSTALL`"") }
        $said = Join-Path $work "said"
        $done = Start-Process -FilePath $setup -ArgumentList $words -Wait -PassThru -RedirectStandardError $said
        $told = "$(Get-Content -Raw $said -ErrorAction SilentlyContinue)".Trim()
        if ($done.ExitCode -ne 0) { throw "RexCee install: it was not installed. $told" }

        $key = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\RexCee"
        $folder = (Get-ItemProperty $key).InstallLocation
        Write-Host "RexCee install: RexCee $version is in $folder, and in the Start menu"
        if ($told) { Write-Host $told }
        # This window has the Path that it began with.
        if (($env:Path -split ";") -notcontains $folder) { $env:Path = "$env:Path;$folder" }
        Write-Host "RexCee install: the command rexcee works here and in new terminals"
    }
    finally {
        Remove-Item -Recurse -Force $work -ErrorAction SilentlyContinue
    }
}
