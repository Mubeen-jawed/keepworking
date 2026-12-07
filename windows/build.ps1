# Builds keepworking.exe (~50 KB, .NET Framework 4.8, built into Windows 10/11) and the
# keepworking-setup.exe installer into windows\dist.
#
# Needs the .NET SDK (winget install Microsoft.DotNet.SDK.8) and Inno Setup
# (winget install JRSoftware.InnoSetup) for the installer.
#
#   .\build.ps1              build app + installer
#   .\build.ps1 -Website     also copy the installer into website\public\downloads
param([switch]$Website)

$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
$dist = Join-Path $root 'dist'
New-Item -ItemType Directory -Force $dist | Out-Null

dotnet build (Join-Path $root 'Sleepless\Sleepless.csproj') -c Release -nologo
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

$iscc = @(
    (Get-Command iscc -ErrorAction SilentlyContinue).Source,
    "$env:LOCALAPPDATA\Programs\Inno Setup 6\ISCC.exe",
    "${env:ProgramFiles(x86)}\Inno Setup 6\ISCC.exe",
    "$env:ProgramFiles\Inno Setup 6\ISCC.exe"
) | Where-Object { $_ -and (Test-Path $_) } | Select-Object -First 1
if (-not $iscc) { throw "Inno Setup not found. Install it with: winget install JRSoftware.InnoSetup" }

& $iscc /Q (Join-Path $root 'installer\keepworking.iss')
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

$setup = Join-Path $dist 'keepworking-setup.exe'
Write-Host ("Built {0} ({1:N0} KB)" -f $setup, ((Get-Item $setup).Length / 1KB))

if ($Website) {
    $downloads = Join-Path $root '..\website\public\downloads'
    Copy-Item $setup $downloads -Force
    Write-Host "Copied to $downloads"
}
