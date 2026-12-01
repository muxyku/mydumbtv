# Shared helpers for the mydumbtv scripts. Dot-source it:  . "$PSScriptRoot\common.ps1"

$ErrorActionPreference = 'Stop'

function Find-Adb {
  $cmd = Get-Command adb -ErrorAction SilentlyContinue
  if ($cmd) { return $cmd.Source }
  $winget = Get-ChildItem "$env:LOCALAPPDATA\Microsoft\WinGet\Packages" -Recurse -Filter adb.exe -ErrorAction SilentlyContinue |
    Select-Object -First 1
  if ($winget) { return $winget.FullName }
  throw "adb not found. Install it with:  winget install --id Google.PlatformTools --exact"
}

$script:Adb = Find-Adb
$script:LogFile = Join-Path (Split-Path $PSScriptRoot -Parent) 'changes.log'

function Connect-Tv([string]$Tv) {
  if (-not $Tv) { throw "Give the TV's IP address with -Tv (Settings > Network and Internet > your network)." }
  $script:Serial = if ($Tv -match ':\d+$') { $Tv } else { "${Tv}:5555" }
  & $script:Adb connect $script:Serial | Out-Null
  for ($i = 0; $i -lt 20; $i++) {
    if (((& $script:Adb devices) -join "`n") -match ([regex]::Escape($script:Serial) + '\s+device')) { return }
    if ($i -eq 0) { Write-Host "Press Allow on the TV (leave 'Always allow' unticked)." }
    Start-Sleep 3
    & $script:Adb connect $script:Serial | Out-Null
  }
  throw "Could not connect to $script:Serial. Is USB debugging on, and is this PC on the same network?"
}

# Read-only command on the TV: returns its output lines.
function Get-Tv([string]$cmd) { & $script:Adb -s $script:Serial shell $cmd }

# Changing command on the TV: printed, logged to changes.log, skipped under -DryRun.
function Invoke-Tv([string]$cmd) {
  Write-Host "  > $cmd"
  $script:Changes++
  if ($DryRun) { return }
  $out = ((& $script:Adb -s $script:Serial shell $cmd) -join ' ').Trim()
  "$(Get-Date -Format s)  $cmd  =>  $out" | Add-Content -Encoding utf8 $script:LogFile
  if ($out) { Write-Host "    $out" }
}
$script:Changes = 0

function Read-PkgList([string[]]$lines) {
  $lines | Where-Object { $_ -like 'package:*' } | ForEach-Object { $_.Trim().Substring(8) }
}

# Package names from a data list: one per line, '#' starts a comment.
function Read-DataList([string]$path) {
  Get-Content $path | ForEach-Object { ($_ -replace '#.*$', '').Trim() } | Where-Object { $_ }
}

function Get-InstalledPackages { Read-PkgList (Get-Tv 'pm list packages') }
function Get-DisabledPackages  { Read-PkgList (Get-Tv 'pm list packages -d') }

# RECORD_AUDIO grant per user profile: lines of "user package true|false".
function Get-MicGrants([string[]]$packages) {
  foreach ($p in $packages) {
    $user = $null
    foreach ($l in (Get-Tv "dumpsys package $p")) {
      if ($l -match '^\s+User (\d+):') { $user = $Matches[1] }
      if ($user -ne $null -and $l -match 'android.permission.RECORD_AUDIO: granted=(\w+)') { "$user $p $($Matches[1])" }
    }
  }
}

$script:MicApps = 'com.google.android.apps.tv.launcherx', 'com.google.android.katniss'
