# restore.ps1 - puts the TV back to a snapshot taken with snapshot.ps1.
#
#   .\scripts\restore.ps1 -Tv 192.168.1.50 -Snapshot before  -DryRun   # what would change
#   .\scripts\restore.ps1 -Tv 192.168.1.50 -Snapshot before            # the TV as it was at the start
#   .\scripts\restore.ps1 -Tv 192.168.1.50 -Snapshot cleaned           # any later save
#
# It compares the TV with the snapshot and changes only what differs: switched-off apps,
# apps installed since (SmartTube, dumbtv home), the settings these scripts touch, app
# permissions and microphone grants. A factory reset also undoes all of it.
param([Parameter(Mandatory)][string]$Tv, [Parameter(Mandatory)][string]$Snapshot, [switch]$DryRun)
. "$PSScriptRoot\common.ps1"

$snap = if (Test-Path $Snapshot) { $Snapshot } else { Join-Path (Split-Path $PSScriptRoot -Parent) "snapshots\$Snapshot" }
if (-not (Test-Path "$snap\packages-disabled.txt")) { throw "No snapshot at $snap" }
Connect-Tv $Tv
"# --- restore.ps1 -> $(Split-Path $snap -Leaf) $(if ($DryRun) {'(dry run)'}) $(Get-Date -Format s)" | Add-Content -Encoding utf8 $script:LogFile

function Get-SnapValue([string]$file, [string]$key) {
  $line = Get-Content "$snap\$file" | Where-Object { $_ -like "$key=*" } | Select-Object -First 1
  if ($line) { $line.Substring($key.Length + 1).Trim() } else { $null }
}
function Sync-Setting([string]$ns, [string]$key) {
  $want = Get-SnapValue "settings-$ns.txt" $key
  $now = ((Get-Tv "settings get $ns $key") -join '').Trim()
  if ($null -eq $want -or $want -eq '' -or $want -eq 'null') {
    if ($now -ne 'null' -and $now -ne '') { Invoke-Tv "settings delete $ns $key" }
  } elseif ($now -ne $want) { Invoke-Tv "settings put $ns $key '$want'" }
}
function Sync-AppOps([string]$pkg, [string]$file) {
  if (-not (Test-Path "$snap\$file")) { return }
  $now = (Get-Tv "appops get $pkg") -join "`n"
  foreach ($line in Get-Content "$snap\$file") {
    # "Uid mode:" lines follow the app's runtime permissions and cannot be set per package.
    if ($line -match '^(\w+): (\w+)') {
      $op = $Matches[1]; $mode = $Matches[2]
      if ($now -notmatch "(?m)^${op}: ${mode}\b") { Invoke-Tv "appops set $pkg $op $mode" }
    }
  }
}

Write-Host "1. Apps switched on and off as in the snapshot"
$wantOff = Read-PkgList (Get-Content "$snap\packages-disabled.txt")
$nowOff = Get-DisabledPackages
$present = Get-InstalledPackages
foreach ($p in $nowOff)  { if ($wantOff -notcontains $p) { Invoke-Tv "pm enable --user 0 $p" } }
foreach ($p in $wantOff) { if ($nowOff -notcontains $p -and $present -contains $p) { Invoke-Tv "pm disable-user --user 0 $p" } }

Write-Host "2. Apps installed after the snapshot are removed"
$wasThird = Read-PkgList (Get-Content "$snap\packages-thirdparty.txt")
foreach ($p in Read-PkgList (Get-Tv 'pm list packages -3')) { if ($wasThird -notcontains $p) { Invoke-Tv "pm uninstall $p" } }

Write-Host "3. Settings"
foreach ($k in 'private_dns_mode', 'private_dns_specifier', 'tcl_diagnostic_status', 'verifier_verify_adb_installs',
               'alarm_manager_constants', 'window_animation_scale', 'transition_animation_scale', 'animator_duration_scale') { Sync-Setting global $k }
foreach ($k in 'screensaver_components', 'enabled_accessibility_services', 'accessibility_enabled') { Sync-Setting secure $k }

Write-Host "4. App permissions"
Sync-AppOps com.tcl.usercenter appops-usercenter.txt
Sync-AppOps com.esaba.downloader appops-downloader.txt
Sync-AppOps com.google.android.apps.tv.launcherx appops-mic-launcherx.txt
Sync-AppOps com.google.android.katniss appops-mic-katniss.txt

Write-Host "5. Microphone grants"
if (Test-Path "$snap\mic-grants.txt") {
  $want = Get-Content "$snap\mic-grants.txt" | Where-Object { $_ }
  foreach ($g in Get-MicGrants $script:MicApps) {
    $user, $pkg, $granted = $g -split ' '
    $w = $want | Where-Object { $_ -like "$user $pkg *" } | Select-Object -First 1
    if (-not $w) { continue }
    $wantGranted = ($w -split ' ')[2]
    if ($wantGranted -eq 'true' -and $granted -eq 'false') { Invoke-Tv "pm grant --user $user $pkg android.permission.RECORD_AUDIO" }
    if ($wantGranted -eq 'false' -and $granted -eq 'true') { Invoke-Tv "pm revoke --user $user $pkg android.permission.RECORD_AUDIO" }
  }
} else { Write-Host "  (this snapshot has no microphone record; skipped)" }

if ($script:Changes -eq 0) { Write-Host "Nothing to change: the TV matches the snapshot." }
elseif ($DryRun) { Write-Host "Dry run: $script:Changes changes would be made." }
else { Write-Host "Done: $script:Changes changes. Wait about 40 seconds, then restart the TV." }
Write-Host "By hand: Apps-only mode is a Google account setting adb cannot change."
Write-Host "  Settings > Accounts and sign-in > your account > Apps-only mode."
