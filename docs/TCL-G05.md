# TCL Smart TV Pro G05: what I found

These notes come from one TCL G05 that I read and changed over ADB in December 2026. Other TCL
builds may behave differently, so it's worth checking each point on your own set.

```
ro.product.name      G05_4K_GB
ro.product.model     Smart TV Pro
ro.build.fingerprint TCL/G05_4K_GB/G05:11/AR2101/AR26:user/release-keys
Android              11 (sdk 30), security patch 2024-07-05
kernel               4.19.116+
CPU                  MediaTek MT5889, armeabi-v7a only
RAM                  about 2.7 GB
Home screen          Google TV (com.google.android.apps.tv.launcherx)
```

## Getting in

- Go to Settings > System > About and press OK on **Android TV OS build** seven times. Developer
  options then appears under Settings > System.
- On this set, USB debugging also opens network ADB on port 5555. There's no Wireless
  debugging screen with a pairing code, so the connection isn't encrypted. Switch debugging off
  again when you're done.
- The first `adb connect` shows an Allow prompt on the TV. It's safer to leave "Always allow"
  unticked.
- `screencap -p` prints two lines of debug text before the PNG data when it writes to stdout.
  Strip everything before the PNG header, or save the file on the TV and pull it.

## Things TCL does that you'll run into

**TclAppBoot blocks background services.** TCL's app-boot manager won't start a service for an
app unless that app has the `APP_AUTO_START` app-op. The log line looks like
`TclAppBoot ... reason = 'callee_does't_have_OP_AUTO_START_permission.'`. On this Android 11
build the op is called `APP_AUTO_START`, while the newer TCL G08 (Android 14) in dumbtv's
catalog calls it `AUTO_START`. To allow one app:

```
adb shell appops set <package> APP_AUTO_START allow
```

The same blocker also stops SmartTube's background channel updater, which is harmless.

**com.tcl.usercenter comes back.** It switches itself back on every time the TV starts, so it's
kept from running in the background instead (`RUN_ANY_IN_BACKGROUND ignore`), and that holds.

**com.tcl.guard keeps a process.** After `pm disable-user`, its process still starts with the TV
under the system user. Its components stay switched off.

**The power button only puts the TV to sleep.** `ro.config.fastboot=on` and
`sys.tcl.strStatus=true` mean the power button suspends to RAM, so apps stay in memory.
`persist.tcl.totalstrtimes` counts the sleeps, and it was at 431 on this set. For a real
restart, use Settings > System > Restart.

**There's a second user profile.** `pm list users` shows user 10 (`new_user`), which isn't
running. Permissions are per user, so when it matters, like with the microphone, revoke them
for both.

## The Google TV home can't be switched off here

dumbtv's notes report that on a TCL G05, switching off `launcherx` doesn't survive a restart,
and that switching it off without `com.google.android.tungsten.setupwraith` (which also answers
HOME) can crash-loop `system_server`. A crash loop can take ADB down with it, and then a factory
reset is the only way out. So I left both on, and mydumbtv's home covers Google TV's instead.
[HOW-IT-WORKS.md](HOW-IT-WORKS.md#the-home-screen) explains how.

## The microphone

"Hey Google" listening ran in `com.google.android.katniss` as a foreground service, and its last
use of the microphone was minutes before I switched it off. After the cleanup:

- `katniss` and `com.google.android.tv.assistant` are switched off.
- `RECORD_AUDIO` is revoked from `katniss` and `launcherx` for user 0 and user 10.
- `com.tcl.micmanager` is switched off. Its config already said
  `odm.tcl.micmanager.enable=false`, but it was running anyway.
- `dumpsys audio` shows no recording clients.

Some TCL sets have a physical microphone switch on the bottom edge. If yours has one, use it.

## Memory

These were measured with the TV idle on the home screen and apps closed.

| State | MemAvailable |
|---|---|
| Before any change | 1,103 MB |
| After the cleanup | 1,349 MB |
| With mydumbtv's home (Google TV's stays loaded) | 1,371 MB, against 1,435 MB just before it |

The custom home costs about 60 MB, because Google TV's home stays loaded underneath it. Google
TV's home uses about 70 MB while it's hidden, compared with about 260 MB when it's on screen.
Apps-only mode made no measurable difference once Google TV's home was hidden.
