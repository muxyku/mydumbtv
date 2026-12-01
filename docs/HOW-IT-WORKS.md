# How it works

Everything here goes through ADB, the developer tool that ships with Android. It doesn't need
root, and nothing is written to `/system`. Apps are switched off with `pm disable-user`, so
`pm enable` or a factory reset brings them back.

## The order I did things in

1. **Read before touching anything.** `snapshot.ps1` saves the package lists, settings,
   app-ops and microphone grants, and `restore.ps1` can put the TV back to any snapshot.
2. **Check the TV for anything suspicious.** I looked at which apps can install other apps,
   which ones have accessibility, device admin, VPN or notification access, and what's sitting
   in the Download folder. [SECURITY.md](SECURITY.md) has the details.
3. **Switch off ads, tracking and clutter** with `cleanup.ps1` and `data/tcl-g05/disable.txt`.
4. **Restart and check.** One TCL service switched itself back on, so it's now kept from
   running in the background instead.
5. **Block ad and tracker servers** with Android's own Private DNS, pointed at an ad-blocking
   resolver over DNS-over-TLS. There's no extra app running for it.
6. **Replace YouTube's ads** with SmartTube, from a checksum-pinned release.
7. **Turn the microphone off.**
8. **Swap the home screen** for dumbtv home with the Google TV patch.
9. **Take another snapshot** of the finished state.

## cleanup.ps1

| Step | What it changes |
|---|---|
| Screensaver | Sets `screensaver_components` to the plain `com.android.dreams.basic/.Colors` before Google's ambient screensaver is switched off. |
| Packages | Switches off each line of `disable.txt` that's installed, still on, and not on `never-disable.txt`. |
| TCL account service | Keeps `com.tcl.usercenter` from running in the background. |
| Downloader | If it's installed, it can't install apps any more. |
| TCL diagnostics | Sets `tcl_diagnostic_status` to 0. |
| Microphone | Revokes `RECORD_AUDIO` from the Google TV home and the Assistant on every user profile, and sets their app-op to ignore. |
| DNS | Sets `private_dns_mode hostname` and `private_dns_specifier dns.adguard-dns.com`. You can pick another resolver with `-Dns` or skip this with `-NoDns`. |
| Animations | Optional. `-AnimationScale 0.3` sets all three animation scales. |

DNS can't block the ads inside YouTube, because they come from the same servers as the videos.
dumbtv's [YOUTUBE.md](https://github.com/humblemuzzu/dumbtv/blob/main/docs/YOUTUBE.md)
explains why. SmartTube has no ad code at all. The stock YouTube app stays installed, because
casting YouTube from a phone goes through it.

## The home screen

dumbtv home is a small open-source launcher written in plain Java, with no libraries and no
internet permission. On a Fire TV it takes over the HOME button with an accessibility service
called the Guard, which waits for Amazon's home screen and covers it. `launcher/google-tv.patch`
teaches it to do the same on Google TV:

| File | What changed |
|---|---|
| `Guard.java` | It watches for Google TV's home (`launcherx/.home.HomeActivity`) as well as Amazon's. |
| `Guard.java` | It takes over once after the TV starts. Google TV draws its home before accessibility services start, so no window event ever reports it. |
| `Guard.java` | It retries that takeover for up to 90 seconds. Android 11 blocks a background start when the cover window isn't visible yet, which happens while the TV is busy starting up. The retries stop as soon as you open an app. |
| `Catalog.java` | The tuner tile opens TCL's Live TV (`com.tcl.tv`) as well as Amazon's. |
| `Home.java`, `Hero.java` | They use the Guard's stock-home check in place of Amazon's package name. |
| `Glide.java` (new) | It eases the page and each row to the focused tile over 260 ms. It keeps its own clock, so a low animation scale still leaves it smooth. |

The Guard only receives window-state events. Android lists it as
`capabilities=0, eventTypes=TYPE_WINDOW_STATE_CHANGED`, which means it learns which screen
opened and can't see anything on it. The app has no internet permission, and on Android 11 the
only permission it uses is `RECEIVE_BOOT_COMPLETED`.

`install-launcher.ps1` also sets two things:

- `appops set tv.dumbtv.home APP_AUTO_START allow`, because TCL's TclAppBoot blocks the Guard
  otherwise.
- `alarm_manager_constants min_futurity=0`, so the Guard's launch alarm fires straight away.
  dumbtv's own `install.sh` sets the same thing on Fire OS.

Pressing HOME while Google TV's home is already in front doesn't send a window event. That
only happens before the first takeover, and the takeover after a restart covers it. I chose
not to give the Guard access to key presses to catch it, so it keeps seeing nothing beyond
window changes.

## Undo

`restore.ps1 -Snapshot <name>` compares the TV with a snapshot and only changes what's
different. Apps-only mode is a Google account setting that ADB can't change, so the script
reminds you where to switch it.
