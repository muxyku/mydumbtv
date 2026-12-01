# dumbtv home for Google TV

`google-tv.patch` applies to [dumbtv](https://github.com/humblemuzzu/dumbtv) at commit
`c958e1b` (dumbtv home 1.13). It adds Google TV support and smooth scrolling. You'll find what
each change does in [docs/HOW-IT-WORKS.md](../docs/HOW-IT-WORKS.md#the-home-screen).

## Build

From Git Bash:

```bash
export JAVA_HOME="/c/Program Files/Microsoft/jdk-17.0.21.103-hotspot"   # your JDK 17
export ANDROID_HOME="$LOCALAPPDATA/Android/Sdk"                          # your Android SDK
export DUMBTV_KEYSTORE="$HOME/.mydumbtv/home.keystore"                   # kept outside the repo
export DUMBTV_KEYPASS='a password of your own'
./build.sh
```

`build.sh` clones dumbtv at that commit into `work/`, applies the patch and runs dumbtv's own
`launcher/build.sh`. The APK ends up in `out/dumbtv-home-google-tv.apk`. Keep the keystore
somewhere safe, because updates have to be signed with the same key.

## Install

```powershell
.\scripts\install-launcher.ps1 -Tv 192.168.1.50
```

## Remove

Turning off Settings > System > Accessibility > dumbtv home button brings Google TV's home back
straight away. `restore.ps1` removes the app and its settings.
