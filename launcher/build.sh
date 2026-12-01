#!/usr/bin/env bash
# Builds dumbtv home with the Google TV changes in google-tv.patch.
#
# It clones humblemuzzu/dumbtv at the commit the patch was made against, applies the
# patch and runs dumbtv's own launcher/build.sh. The APK lands in launcher/out/.
#
# Needs: git, a JDK 17, and an Android SDK with platforms;android-25 and build-tools.
#   ANDROID_HOME      the Android SDK
#   JAVA_HOME         a JDK 17
#   DUMBTV_KEYSTORE   signing keystore (created on first build if missing)
#   DUMBTV_KEYPASS    its password. Pick your own; keep both private.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"

UPSTREAM=https://github.com/humblemuzzu/dumbtv.git
COMMIT=c958e1b78bdc64441fd2d5e14a5954e1b909818d   # dumbtv home 1.13

[[ -n ${DUMBTV_KEYPASS:-} ]] || { echo "error: set DUMBTV_KEYPASS to a password of your own" >&2; exit 1; }

SRC=work/dumbtv
if [[ ! -d $SRC/.git ]]; then
  mkdir -p work
  git init -q "$SRC"
  git -C "$SRC" remote add origin "$UPSTREAM"
fi
git -C "$SRC" fetch -q --depth 1 origin "$COMMIT"
git -C "$SRC" checkout -q --force "$COMMIT"
git -C "$SRC" clean -qfd launcher
git -C "$SRC" apply --whitespace=nowarn "$PWD/google-tv.patch"
echo "patched dumbtv $COMMIT"

# Git Bash on Windows: the Windows javac cannot read /tmp paths, so build in a Windows temp dir.
if [[ ${OS:-} == Windows_NT && -z ${TMPDIR_SET:-} ]]; then
  TMPDIR=$(cygpath -m "${TEMP:-$PWD/work}")
  export TMPDIR
fi

MIN_SDK=25 bash "$SRC/launcher/build.sh"
mkdir -p out
cp "$SRC/launcher/build/dumbtv-home.apk" out/dumbtv-home-google-tv.apk
echo "built launcher/out/dumbtv-home-google-tv.apk"
