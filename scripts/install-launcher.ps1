# install-launcher.ps1 - installs dumbtv home (Google TV build) and lets it take over the HOME button.
# Build the APK first with launcher/build.sh.
#
#   .\scripts\install-launcher.ps1 -Tv 192.168.1.50 [-Apk launcher\out\dumbtv-home-google-tv.apk] [-DryRun]
#
# Google TV's own home is left installed and enabled. dumbtv home's Guard, an accessibility
# service that only sees which screen opened, covers it whenever it comes up.
param(
  [Parameter(Mandatory)][string]$Tv,
  [string]$Apk = '',
  [switch]$DryRun
)
. "$PSScriptRoot\common.ps1"
if (-not $Apk) { $Apk = "$PSScriptRoot\..\launcher\out\dumbtv-home-google-tv.apk" }
if (-not (Test-Path $Apk)) { throw "No APK at $Apk. Build it with launcher/build.sh first." }
Connect-Tv $Tv
$pkg = 'tv.dumbtv.home'
$guard = "$pkg/$pkg.Guard"
"# --- install-launcher.ps1 $(if ($DryRun) {'(dry run)'}) $(Get-Date -Format s)" | Add-Content -Encoding utf8 $script:LogFile

Write-Host "1. Install (if the TV asks about an app built for an older Android, choose Install anyway)"
Write-Host "  > adb install -r $(Split-Path $Apk -Leaf)"
if (-not $DryRun) {
  $out = (& $script:Adb -s $script:Serial install -r $Apk 2>&1) -join ' '
  "$(Get-Date -Format s)  adb install -r $(Split-Path $Apk -Leaf)  =>  $out" | Add-Content -Encoding utf8 $script:LogFile
  Write-Host "    $out"
  & $script:Adb connect $script:Serial | Out-Null
}

Write-Host "2. TCL's TclAppBoot blocks background services unless the app has APP_AUTO_START"
if (((Get-Tv "appops get $pkg APP_AUTO_START") -join '') -notmatch ': allow') {
  Invoke-Tv "appops set $pkg APP_AUTO_START allow"
}

Write-Host "3. Let the Guard's launch alarm fire at once (Android 11 holds alarms back otherwise)"
if (((Get-Tv 'settings get global alarm_manager_constants') -join '') -notmatch 'min_futurity=0') {
  Invoke-Tv 'settings put global alarm_manager_constants min_futurity=0'
}

Write-Host "4. Switch the Guard on"
$enabled = ((Get-Tv 'settings get secure enabled_accessibility_services') -join '').Trim()
if ($enabled -notmatch [regex]::Escape($guard)) {
  $list = if ($enabled -and $enabled -ne 'null') { "${enabled}:$guard" } else { $guard }
  Invoke-Tv "settings put secure enabled_accessibility_services $list"
}
if (((Get-Tv 'settings get secure accessibility_enabled') -join '').Trim() -ne '1') {
  Invoke-Tv 'settings put secure accessibility_enabled 1'
}

if (-not $DryRun) {
  Start-Sleep 6
  $bound = (Get-Tv 'dumpsys accessibility') -join "`n"
  if ($bound -match 'Bound services:\{Service\[label=dumbtv') { Write-Host "Guard is running. Press HOME on the remote." }
  else { Write-Host "Guard is enabled but not running yet. Check 'adb logcat -s TclAppBoot' and restart the TV." }
}
