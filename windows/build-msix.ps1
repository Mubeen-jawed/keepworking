# Builds the Microsoft Store package: windows\dist\keepworking.msix
#
#   .\build-msix.ps1          Store package (unsigned; the Store signs it). Upload it in Partner Center.
#   .\build-msix.ps1 -Test    Also registers the package on this PC, so you can try it exactly as a
#                             Store install runs. Needs Developer Mode (Settings > System > For developers).
#   .\build-msix.ps1 -Remove  Uninstalls that test copy.
#
# The package identity comes from store\identity.json (copy the values from Partner Center).
# Needs the .NET SDK. The packaging tools (makeappx, makepri) are downloaded on first use.
param([switch]$Test, [switch]$Remove)

$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
$dist = Join-Path $root 'dist'
$stage = Join-Path $dist 'msix'
$identity = Get-Content (Join-Path $root 'store\identity.json') -Raw | ConvertFrom-Json

if ($Remove) {
    Get-AppxPackage -Name $identity.IdentityName | Remove-AppxPackage
    Write-Host "Removed the test copy."
    return
}

# --- packaging tools: Windows SDK if installed, otherwise Microsoft's SDK BuildTools NuGet package
function Find-Tool([string]$name) {
    $kits = Get-ChildItem "${env:ProgramFiles(x86)}\Windows Kits\10\bin\*\x64\$name" -ErrorAction SilentlyContinue |
        Sort-Object FullName -Descending | Select-Object -First 1
    if ($kits) { return $kits.FullName }
    $local = Get-ChildItem (Join-Path $root '.tools') -Recurse -Filter $name -ErrorAction SilentlyContinue |
        Where-Object { $_.FullName -match '\\x64\\' } | Select-Object -First 1
    if ($local) { return $local.FullName }
    return $null
}

if (-not (Find-Tool 'makeappx.exe')) {
    Write-Host "Downloading the Windows SDK packaging tools (one time)..."
    $tools = Join-Path $root '.tools'
    New-Item -ItemType Directory -Force $tools | Out-Null
    $versions = (Invoke-RestMethod 'https://api.nuget.org/v3-flatcontainer/microsoft.windows.sdk.buildtools/index.json').versions |
        Where-Object { $_ -notmatch '-' }
    $v = $versions[-1]
    $zip = Join-Path $tools 'buildtools.zip'
    Invoke-WebRequest "https://api.nuget.org/v3-flatcontainer/microsoft.windows.sdk.buildtools/$v/microsoft.windows.sdk.buildtools.$v.nupkg" -OutFile $zip -UseBasicParsing
    Expand-Archive $zip (Join-Path $tools 'buildtools') -Force
    Remove-Item $zip
}
$makeappx = Find-Tool 'makeappx.exe'
$makepri = Find-Tool 'makepri.exe'

# --- build the app
dotnet build (Join-Path $root 'Sleepless\Sleepless.csproj') -c Release -nologo -v q
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
$bin = Join-Path $root 'Sleepless\bin\Release\net48'

# --- stage the package contents
if (Test-Path $stage) { Remove-Item $stage -Recurse -Force }
New-Item -ItemType Directory -Force $stage | Out-Null
Copy-Item "$bin\keepworking.exe", "$bin\keepworking.exe.config" $stage
Copy-Item (Join-Path $root 'store\Assets') $stage -Recurse

$manifest = Get-Content (Join-Path $root 'store\AppxManifest.template.xml') -Raw
foreach ($key in 'IdentityName', 'Publisher', 'PublisherDisplayName', 'Version') {
    $manifest = $manifest.Replace("{{$key}}", [Security.SecurityElement]::Escape($identity.$key))
}
[IO.File]::WriteAllText((Join-Path $stage 'AppxManifest.xml'), $manifest, (New-Object Text.UTF8Encoding $false))

# resources.pri lets Windows pick the right logo size (scale-200, targetsize-24, ...).
$priConfig = Join-Path $dist 'priconfig.xml'
& $makepri createconfig /cf $priConfig /dq en-US /pv 10.0.0 /o | Out-Null
# One package, not a bundle: keep every logo size in the main resources.pri (no split per scale).
[xml]$cfg = Get-Content $priConfig
$cfg.resources.SelectNodes('packaging') | ForEach-Object { [void]$_.ParentNode.RemoveChild($_) }
$cfg.Save($priConfig)
& $makepri new /pr $stage /cf $priConfig /mn (Join-Path $stage 'AppxManifest.xml') /of (Join-Path $stage 'resources.pri') /o | Out-Null
if ($LASTEXITCODE -ne 0) { throw "makepri failed" }
Remove-Item $priConfig

if ($Test) {
    # Registering the staged folder runs it as a packaged app (same as a Store install), unsigned.
    Get-AppxPackage -Name $identity.IdentityName | Remove-AppxPackage -ErrorAction SilentlyContinue
    Add-AppxPackage -Register (Join-Path $stage 'AppxManifest.xml')
    Write-Host "Registered the test copy. Open keepworking from Start. Remove it with .\build-msix.ps1 -Remove"
    return
}

# --- pack
$msix = Join-Path $dist 'keepworking.msix'
& $makeappx pack /d $stage /p $msix /o | Out-Null
if ($LASTEXITCODE -ne 0) { throw "makeappx failed" }
Write-Host ("Built {0} ({1:N0} KB). Upload it in Partner Center > your app > Packages." -f $msix, ((Get-Item $msix).Length / 1KB))
