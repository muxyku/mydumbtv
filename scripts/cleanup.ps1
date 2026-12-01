# cleanup.ps1 - the ads, tracking and microphone cleanup for a TCL G05 (Google TV, Android 11).
# Take a snapshot first:  .\scripts\snapshot.ps1 -Tv <ip> -Name before
#
#   .\scripts\cleanup.ps1 -Tv 192.168.1.50 -DryRun        # shows what would change
#   .\scripts\cleanup.ps1 -Tv 192.168.1.50                # does it
#   .\scripts\cleanup.ps1 -Tv 192.168.1.50 -AnimationScale 0.3
#
# Only sends a change when the TV is not already in that state, so it is safe to run again.
param(
  [Parameter(Mandatory)][string]$Tv,
  [string]$List = '',
  [string]$Dns = 'dns.adguard-dns.com',
  [switch]$NoDns,
  [double]$AnimationScale = 0,
  [switch]$DryRun
)
. "$PSScriptRoot\common.ps1"
if (-not $List) { $List = "$PSScriptRoot\..\data\tcl-g05\disable.txt" }
Connect-Tv $Tv
"# --- cleanup.ps1 $(if ($DryRun) {'(dry run)'}) $(Get-Date -Format s)" | Add-Content -Encoding utf8 $script:LogFile

$never     = Read-DataList "$PSScriptRoot\..\data\tcl-g05\never-disable.txt"
$installed = Get-InstalledPackages
$disabled  = Get-DisabledPackages

Write-Host "1. Screensaver: the plain built-in one (Google's ambient one shows promo art)"
$plain = 'com.android.dreams.basic/.Colors'
if (((Get-Tv 'settings get secure screensaver_components') -join '').Trim() -ne $plain) {
  Invoke-Tv "settings put secure screensaver_components $plain"
}

Write-Host "2. Switch off ads, tracking, voice and unused apps"
foreach ($p in Read-DataList $List) {
  if ($never -contains $p)       { Write-Host "  skip $p (on never-disable.txt)"; continue }
  if ($installed -notcontains $p) { continue }
  if ($disabled -notcontains $p)  { Invoke-Tv "pm disable-user --user 0 $p" }
}

Write-Host "3. TCL account service: TCL switches it back on at boot, so it is kept from running in the background"
if ($installed -contains 'com.tcl.usercenter') {
  $ops = (Get-Tv 'appops get com.tcl.usercenter') -join "`n"
  foreach ($op in 'RUN_ANY_IN_BACKGROUND', 'RUN_IN_BACKGROUND') {
    if ($ops -notmatch "(?m)^${op}: ignore") { Invoke-Tv "appops set com.tcl.usercenter $op ignore" }
  }
}

Write-Host "4. Downloader can no longer install apps (Settings > Apps > Security and restrictions > Unknown sources gives it back)"
if ($installed -contains 'com.esaba.downloader') {
  if (((Get-Tv 'appops get com.esaba.downloader REQUEST_INSTALL_PACKAGES') -join '') -notmatch ': deny') {
    Invoke-Tv 'appops set com.esaba.downloader REQUEST_INSTALL_PACKAGES deny'
  }
}

Write-Host "5. TCL diagnostics reporting off"
if (((Get-Tv 'settings get global tcl_diagnostic_status') -join '').Trim() -eq '1') {
  Invoke-Tv 'settings put global tcl_diagnostic_status 0'
}

Write-Host "6. Microphone: no permission for Google TV home or the Assistant, on every user profile"
foreach ($g in Get-MicGrants $script:MicApps) {
  $user, $pkg, $granted = $g -split ' '
  if ($granted -eq 'true') { Invoke-Tv "pm revoke --user $user $pkg android.permission.RECORD_AUDIO" }
}
foreach ($pkg in $script:MicApps) {
  if ($installed -contains $pkg -and ((Get-Tv "appops get $pkg RECORD_AUDIO") -join '') -notmatch 'ignore') {
    Invoke-Tv "appops set $pkg RECORD_AUDIO ignore"
  }
}

if (-not $NoDns) {
  Write-Host "7. Encrypted ad-blocking DNS: $Dns"
  if (((Get-Tv 'settings get global private_dns_specifier') -join '').Trim() -ne $Dns) {
    Invoke-Tv "settings put global private_dns_specifier $Dns"
  }
  if (((Get-Tv 'settings get global private_dns_mode') -join '').Trim() -ne 'hostname') {
    Invoke-Tv 'settings put global private_dns_mode hostname'
  }
}

if ($AnimationScale -gt 0) {
  Write-Host "8. Animation speed ${AnimationScale}x"
  foreach ($k in 'window_animation_scale', 'transition_animation_scale', 'animator_duration_scale') {
    if (((Get-Tv "settings get global $k") -join '').Trim() -ne "$AnimationScale") { Invoke-Tv "settings put global $k $AnimationScale" }
  }
}

if ($script:Changes -eq 0) { Write-Host "Nothing to change: the TV is already cleaned up." }
elseif ($DryRun) { Write-Host "Dry run: $script:Changes changes would be made. Run again without -DryRun." }
else {
  Write-Host "Done: $script:Changes changes, logged in changes.log."
  Write-Host "Wait about 40 seconds before restarting the TV, so it saves the switch-offs."
}
