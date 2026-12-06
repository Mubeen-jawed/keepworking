# Deploys the keepworking site to the VPS over SSH (uses Windows' built-in ssh, scp and tar).
#
# First time (installs Nginx, Node, PM2, HTTPS; asks for your sudo password on the server):
#   .\deploy\deploy.ps1 -Server deploy@203.0.113.10 -Setup -Email you@example.com
#
# Every deploy after that:
#   .\deploy\deploy.ps1 -Server deploy@203.0.113.10
#
# Add -SshKey C:\path\to\key if you don't use your default SSH key.
param(
    [Parameter(Mandatory = $true)][string]$Server,
    [switch]$Setup,
    [string]$Email = "",
    [string]$SshKey = "",
    [string]$Domain = "keepworking.revenuelyft.com",
    [int]$Port = 7006,
    [string]$AppDir = "/var/www/keepworking"
)

$ErrorActionPreference = "Stop"
$web = Split-Path $PSScriptRoot -Parent
$sshArgs = @()
if ($SshKey) { $sshArgs = @("-i", $SshKey) }

function Invoke-Remote([string]$command, [switch]$Tty) {
    $a = $sshArgs + @()
    if ($Tty) { $a += "-t" }
    & ssh @a $Server $command
    if ($LASTEXITCODE -ne 0) { throw "Remote command failed: $command" }
}

function Send-File([string]$local, [string]$remote) {
    & scp @sshArgs -q $local "${Server}:$remote"
    if ($LASTEXITCODE -ne 0) { throw "Upload failed: $local" }
}

# Shell scripts must reach Linux with LF line endings.
function Send-Script([string]$name) {
    $tmp = Join-Path $env:TEMP "keepworking-$name"
    $text = [IO.File]::ReadAllText((Join-Path $PSScriptRoot $name)) -replace "`r`n", "`n"
    [IO.File]::WriteAllText($tmp, $text, (New-Object Text.UTF8Encoding $false))
    Send-File $tmp "/tmp/keepworking-$name"
    Remove-Item $tmp
}

if ($Setup) {
    Write-Host "==> Server setup on $Server" -ForegroundColor Cyan
    Send-Script "server-setup.sh"
    $nginxTmp = Join-Path $env:TEMP "keepworking-nginx.conf"
    ([IO.File]::ReadAllText((Join-Path $PSScriptRoot "nginx.conf")) -replace "`r`n", "`n") | Set-Content -NoNewline -Encoding ascii $nginxTmp
    Send-File $nginxTmp "/tmp/keepworking-nginx.conf"
    Remove-Item $nginxTmp
    Invoke-Remote -Tty "sudo DOMAIN=$Domain PORT=$Port APP_DIR=$AppDir bash /tmp/keepworking-server-setup.sh `$USER '$Email'"
}

Write-Host "==> Packaging $web" -ForegroundColor Cyan
$tarball = Join-Path $env:TEMP "keepworking-release.tgz"
if (Test-Path $tarball) { Remove-Item $tarball }
& "$env:SystemRoot\System32\tar.exe" -czf $tarball `
    --exclude=./node_modules --exclude=./.next --exclude=./.git --exclude=./deploy/*.ps1 `
    -C $web .
if ($LASTEXITCODE -ne 0) { throw "Packaging failed" }
Write-Host ("    {0:N1} MB" -f ((Get-Item $tarball).Length / 1MB))

Write-Host "==> Uploading" -ForegroundColor Cyan
Send-File $tarball "/tmp/keepworking-release.tgz"
Send-Script "release.sh"
Remove-Item $tarball

Write-Host "==> Building and releasing on the server" -ForegroundColor Cyan
Invoke-Remote "bash /tmp/keepworking-release.sh /tmp/keepworking-release.tgz $AppDir $Port"

Write-Host ""
Write-Host "Deployed: https://$Domain" -ForegroundColor Green
