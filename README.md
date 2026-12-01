# mydumbtv

mydumbtv takes the ads, the tracking, the always-listening microphone and the cluttered home
screen out of a TCL Google TV. It works over ADB, it doesn't need root, and every change it
makes is logged so you can undo it.

<p align="center">
  <img src="docs/screens/home.png" alt="mydumbtv home screen on a TCL G05: clock, pinned apps, all apps" width="880">
</p>

| All apps | Options |
|---|---|
| ![All apps](docs/screens/all-apps.png) | ![Options](docs/screens/options.png) |

## Where this comes from

mydumbtv started from [dumbtv](https://github.com/humblemuzzu/dumbtv) by
[@humblemuzzu](https://github.com/humblemuzzu). dumbtv cleans up Fire TVs, and its scripts stop
when they find anything else. Its docs explain that Android TV and Google TV sets can be cleaned
up the same way by hand, and its device catalog has notes from owners who've done it. One of
those notes is about this exact TV.

I read through dumbtv first and then brought its ideas over to my TCL G05:

- Apps are switched off and never deleted, and there's a way back for every change.
- Its Android TV package notes and never-disable list were the starting point for my lists.
- It warns that the Google TV home can't safely be switched off on a G05, so I left it alone.
- Its home screen, dumbtv home, runs here with a small patch that adds Google TV support.
- SmartTube is downloaded from a pinned release and checked against its checksum, as dumbtv does.

What's new here is a set of PowerShell scripts for TCL Google TVs, a package list I tested on
the G05, the microphone shutdown, snapshots you can restore, notes on the TCL quirks I ran into,
and the Google TV and smooth scrolling changes to dumbtv home.

## What it does

| | |
|---|---|
| **Ads and tracking** | It switches off about 20 packages, including Google's feedback and attribution services, TCL's promo rows, stickers, messages and consent tracker, TCL Guard's reporting services and Google's ambient screensaver. They're switched off and can be switched back on at any time. |
| **TCL account service** | TCL switches it back on every time the TV starts, so it's kept from running in the background instead. |
| **Microphone** | It switches off the Google Assistant and TCL's mic manager, and it takes microphone permission away from the Google TV home and the Assistant on every user profile. |
| **DNS** | It sets Android's built-in Private DNS to AdGuard's ad-blocking resolver over an encrypted connection. There's no extra app to keep running. |
| **YouTube** | It installs SmartTube from a pinned release after checking its checksum. The stock YouTube app stays, because casting from a phone needs it. |
| **Home screen** | dumbtv home with Google TV support shows your apps, your inputs, Live TV and a clock. It has no internet permission, and scrolling glides smoothly between rows. |
| **Your apps** | Netflix, Disney+ and everything else you watch stay where they are. The streaming apps in the list are commented out, so you decide which ones go. |
| **Undo** | `snapshot.ps1` saves the TV's state and `restore.ps1` puts it back. |

## Tested on

| TV | Android | Build | Result |
|---|---|---|---|
| TCL Smart TV Pro G05 (G05_4K_GB) | 11 | AR2101 | Everything above works, checked after restarts and a power cycle. |

Settings, HDMI inputs, Live TV, the remote, Chromecast, AirPlay, Netflix, Disney+, YouTube and
SmartTube all kept working. You'll find the details in [docs/TCL-G05.md](docs/TCL-G05.md).

## Before you start

- You'll need a Windows PC on the same network as the TV, with
  [adb](https://developer.android.com/tools/releases/platform-tools) installed:
  `winget install --id Google.PlatformTools --exact`
- On the TV, go to Settings > System > About and press OK on **Android TV OS build** seven
  times. Then go to Settings > System > Developer options and turn on **USB debugging**.
- You'll also need the TV's IP address, which is under Settings > Network and Internet > your
  network.
- To build the home screen, you'll need Git Bash, a JDK 17
  (`winget install --id Microsoft.OpenJDK.17 --exact`) and the Android SDK command-line tools
  with `platforms;android-25` and `build-tools;34.0.0`.

## Quick start

Run these from PowerShell in this folder. The TV will ask you to press Allow the first time.

```powershell
.\scripts\snapshot.ps1 -Tv 192.168.1.50 -Name before        # save the TV as it is now
.\scripts\cleanup.ps1  -Tv 192.168.1.50 -DryRun             # see what would change
.\scripts\cleanup.ps1  -Tv 192.168.1.50                     # make the changes
.\scripts\smarttube.ps1 -Tv 192.168.1.50                    # optional
```

Wait about 40 seconds so the TV saves everything, then restart it with Settings > System >
Restart.

To build the home screen, run this from Git Bash:

```bash
export DUMBTV_KEYPASS='a password of your own'
./launcher/build.sh
```

Then install it from PowerShell and save the finished state:

```powershell
.\scripts\install-launcher.ps1 -Tv 192.168.1.50
.\scripts\snapshot.ps1 -Tv 192.168.1.50 -Name cleaned
```

When you're done, switch USB debugging off again and choose **Revoke USB debugging
authorisations** in the same menu.

It's worth reading [data/tcl-g05/disable.txt](data/tcl-g05/disable.txt) before you run the
cleanup. Each line says what the package does and what you'd lose without it.

## On the TV, with the remote

- **Apps-only mode:** Settings > Accounts and sign-in > your account > Apps-only mode. It hides
  Google's recommendations and stops them being fetched in the background.
- **Ads:** Settings > Privacy > Ads > Delete advertising ID.
- **Usage data:** Settings > Privacy > Usage & diagnostics, then turn it off.
- **SmartTube:** Settings > General > Hide content > Hide shorts everywhere.
- **Your home screen:** Options lets you change the colours, layout, tile size, background and
  app order. Hold OK on any app to move, rename, pin or hide it.

## Undo

```powershell
.\scripts\restore.ps1 -Tv 192.168.1.50 -Snapshot cleaned -DryRun   # back to the finished state
.\scripts\restore.ps1 -Tv 192.168.1.50 -Snapshot before             # back to the start
```

The restore script switches apps back on, removes anything installed since the snapshot, and
resets the settings, permissions and microphone grants these scripts change. A factory reset
undoes everything too.

## Good to know

- **Nothing is written to `/system`.** A factory reset always brings the TV back to how it
  shipped.
- **The power button only puts the TV to sleep.** Apps stay in memory, so it's a good idea to
  restart it now and then with Settings > System > Restart.
- **Snapshots and `changes.log` contain private data**, such as the TV's serial number and your
  Wi-Fi name. `.gitignore` keeps them out of git, and you shouldn't publish them.
- **ADB over the network isn't encrypted on this TV**, so switch debugging off when you're done.

## Documentation

| | |
|---|---|
| [How it works](docs/HOW-IT-WORKS.md) | Each step, the home screen patch, and the reasons behind them. |
| [TCL G05 notes](docs/TCL-G05.md) | TclAppBoot, sleep mode, the microphone and the memory numbers. |
| [Security notes](docs/SECURITY.md) | What I checked, SmartTube, and the risks that remain. |
| [disable.txt](data/tcl-g05/disable.txt) | Every package and what it does. |

## Thanks

Thank you to [@humblemuzzu](https://github.com/humblemuzzu) and everyone who's contributed to
[dumbtv](https://github.com/humblemuzzu/dumbtv). The idea, the method, the home screen and the
device notes that made this TV safe to work on all came from there. A special thanks to the
owners who wrote the TCL G08 and G10 notes in its catalog.

Thanks as well to the projects this builds on:
[SmartTube](https://github.com/yuliskov/SmartTube) by Yuriy Liskov,
[AdGuard DNS](https://adguard-dns.io), and
[cleanyourtv](https://github.com/Gathin23/cleanyourtv) by
[@Gathin23](https://github.com/Gathin23) for Android TV and Google TV.

## Legal

mydumbtv changes settings on a device you own, using the developer tools the manufacturer
ships with it. It doesn't bypass DRM, unlock anything or touch anyone's account. TCL is a
trademark of TCL, and Google TV, Android TV, YouTube and Chromecast are trademarks of Google LLC.
mydumbtv isn't affiliated with or endorsed by TCL, Google or the dumbtv project. Use it at your
own risk.

## Licence

mydumbtv is released under the [MIT licence](LICENSE). `launcher/google-tv.patch` changes
dumbtv home, which the dumbtv contributors release under MIT as well, and their notice is in
[THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md). SmartTube is downloaded from its own releases
under its own licence and isn't bundled here.
