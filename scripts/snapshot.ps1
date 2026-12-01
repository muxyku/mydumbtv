# snapshot.ps1 - saves the TV's current state so restore.ps1 can put it back exactly.
# Read-only on the TV. Take one before any change, and again whenever you reach a state
# you may want to return to.
#
#   .\scripts\snapshot.ps1 -Tv 192.168.1.50 -Name before
#   .\scripts\snapshot.ps1 -Tv 192.168.1.50 -Name cleaned
#
# Snapshots hold private data (serial number, Wi-Fi name, account details in settings).
# They are saved under snapshots\, which .gitignore keeps out of git. Never publish them.
param([Parameter(Mandatory)][string]$Tv, [Parameter(Mandatory)][string]$Name)
. "$PSScriptRoot\common.ps1"
Connect-Tv $Tv

$dir = Join-Path (Split-Path $PSScriptRoot -Parent) "snapshots\$Name"
if (Test-Path $dir) { throw "$dir already exists. Pick another -Name; snapshots are never overwritten." }
New-Item -ItemType Directory $dir | Out-Null

function Save([string]$file, [string]$cmd) { Get-Tv $cmd | Out-File -Encoding utf8 (Join-Path $dir "$file.txt") }
Save getprop                  'getprop'
Save packages-all             'pm list packages -f'
Save packages-disabled        'pm list packages -d'
Save packages-thirdparty      'pm list packages -3'
Save settings-global          'settings list global'
Save settings-secure          'settings list secure'
Save settings-system          'settings list system'
Save meminfo                  'cat /proc/meminfo'
Save storage                  'df -h /data'
Save processes                'ps -A -o RSS,NAME'
Save appops-usercenter        'appops get com.tcl.usercenter'
Save appops-downloader        'appops get com.esaba.downloader'
Save appops-mic-launcherx     'appops get com.google.android.apps.tv.launcherx RECORD_AUDIO'
Save appops-mic-katniss       'appops get com.google.android.katniss RECORD_AUDIO'
Get-MicGrants $script:MicApps | Out-File -Encoding utf8 (Join-Path $dir 'mic-grants.txt')

Get-ChildItem $dir -File | ForEach-Object { $_.IsReadOnly = $true }
$off = (Read-PkgList (Get-Content (Join-Path $dir 'packages-disabled.txt'))).Count
Write-Host "Saved $dir ($off packages switched off). Files are read-only."
