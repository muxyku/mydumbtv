# smarttube.ps1 - installs SmartTube (open source YouTube client for TVs, no ad code).
# Downloads one pinned release from github.com/yuliskov/SmartTube and refuses to install it
# unless its SHA-256 matches. The pin is the same build and hash dumbtv's scripts/youtube.sh uses,
# and GitHub's own release digest for the file agrees.
# The stock YouTube app stays installed: casting YouTube from a phone goes through it.
#
#   .\scripts\smarttube.ps1 -Tv 192.168.1.50 [-DryRun]
param([Parameter(Mandatory)][string]$Tv, [switch]$DryRun)
. "$PSScriptRoot\common.ps1"

$Url    = 'https://github.com/yuliskov/SmartTube/releases/download/32.56s/SmartTube_stable_32.56_universal.apk'
$Sha256 = '4a35b90940612e048e4e9cb9e10379f7db1e84f30375994129f10a571ee04ce5'
$Pkg    = 'org.smarttube.stable'

Connect-Tv $Tv
if ((Get-InstalledPackages) -contains $Pkg) { Write-Host "SmartTube is already installed."; return }

$dir = Join-Path ([IO.Path]::GetTempPath()) "mydumbtv-smarttube-$PID"
New-Item -ItemType Directory -Force $dir | Out-Null
try {
  $apk = Join-Path $dir 'smarttube.apk'
  Write-Host "Downloading $Url"
  $ProgressPreference = 'SilentlyContinue'
  Invoke-WebRequest -UseBasicParsing $Url -OutFile $apk
  $got = (Get-FileHash $apk -Algorithm SHA256).Hash.ToLower()
  if ($got -ne $Sha256) { throw "Checksum mismatch (got $got). Not installing." }
  Write-Host "Checksum matches."
  Write-Host "  > adb install smarttube.apk"
  if (-not $DryRun) {
    $out = (& $script:Adb -s $script:Serial install $apk 2>&1) -join ' '
    "$(Get-Date -Format s)  adb install SmartTube 32.56 (sha256 $Sha256)  =>  $out" | Add-Content -Encoding utf8 $script:LogFile
    Write-Host "    $out"
  }
} finally {
  Remove-Item -Recurse -Force $dir -ErrorAction SilentlyContinue
}
Write-Host "In SmartTube: Settings > General > Hide content > Hide shorts everywhere."
Write-Host "Sign in with a spare Google account, or none."
