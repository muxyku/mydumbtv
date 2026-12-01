# Security notes

## What I checked on the TV first

| Check | How | What I found |
|---|---|---|
| Where apps came from | the installer in `dumpsys package <pkg>` | Every third-party app came from the Play Store. |
| Apps that can install apps | `appops get <pkg> REQUEST_INSTALL_PACKAGES` | Only Downloader, and cleanup.ps1 takes that away. |
| Accessibility services | `settings get secure enabled_accessibility_services` | None. |
| Notification access | `settings get secure enabled_notification_listeners` | Only the Google TV home. |
| Device admins | `dumpsys device_policy` | None. |
| VPN | `settings get secure always_on_vpn_app`, `dumpsys connectivity` | None. |
| Leftover APKs | `find /sdcard -iname '*.apk'` | None. |
| Microphone | `dumpsys appops`, `dumpsys audio` | Google's "Hey Google" listener, which is now off. |

## What I checked in dumbtv before using it

- Apps are switched off with `pm disable-user`, and nothing is uninstalled from `/system`.
- The SmartTube and dumbtv home downloads are pinned by SHA-256 in its scripts.
- dumbtv home has no internet permission.
- Its `contribute.sh` strips IP, MAC and email addresses and serial numbers, and it doesn't
  upload anything.
- Its HaGeZi blocklist is fetched unpinned from jsDelivr. That's only used on Fire OS, so it
  doesn't come into play here.

## SmartTube

SmartTube is open source and widely used, and it's installed from outside the Play Store. There
are fake download sites around, so the script downloads one release from
`github.com/yuliskov/SmartTube` and refuses it unless the SHA-256 matches. The same hash is
pinned in dumbtv's `youtube.sh`, and GitHub's own digest for the file agrees. Android only
accepts later updates signed with the same key. It's best to sign in with a spare Google
account, or not at all.

## Risks that remain

- **ADB over the network isn't encrypted on this TV**, and anyone on your network can try to
  connect. Switch USB debugging off when you're done, and choose "Revoke USB debugging
  authorisations" in Settings > System > Developer options.
- **The TV's security patch level is 2024-07-05.** Keep Play Store updates switched on.
- **Pirate streaming apps** are the usual way Android TVs get malware. mydumbtv takes the
  install permission away from Downloader. If you ever need it back, it's under Settings > Apps >
  Security and restrictions > Unknown sources.

## Reporting a problem

If you find anything that could harm a TV or leak data, open an issue or use Security > Report a
vulnerability on GitHub.
