#!/bin/bash
# Builds the trimmed Godot Android release engine (scripts_tools/engine/custom.py)
# and puts it into android/build/libs/release/godot-lib.template_release.aar,
# which the "Android Release AAB/APK" presets (gradle build) link into the app.
#
# One-time setup (about 450 MB of source + SCons, outside the project):
#   mkdir -p ~/godot-build && cd ~/godot-build
#   python3 -m venv venv && ./venv/bin/pip install scons
#   git clone --depth 1 --branch 4.7.2-stable https://github.com/godotengine/godot.git godot
#   cd godot && python3 misc/scripts/install_swappy_android.py   # frame pacing, as in the official build
# The source must match the editor version (4.7.2-stable, ed1daf0).
# Re-run this after "Install Android Build Template" (that restores the stock engine).
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts_tools/_env.sh
SRC="${GODOT_SRC:-$HOME/godot-build/godot}"
SCONS="${SCONS:-$HOME/godot-build/venv/bin/scons}"
PROFILE="$PWD/scripts_tools/engine/custom.py"
AAR="$PWD/android/build/libs/release/godot-lib.template_release.aar"
# Godot 4.7.2 asks for NDK 29; use the newest installed NDK that has a working compiler
# (a half-installed NDK has no toolchain), unless ANDROID_NDK_VERSION is set.
if [ -z "${ANDROID_NDK_VERSION:-}" ]; then
	for v in $(ls "$ANDROID_HOME/ndk" | sort -V -r); do
		if [ -x "$ANDROID_HOME/ndk/$v/toolchains/llvm/prebuilt/darwin-x86_64/bin/clang++" ]; then ANDROID_NDK_VERSION=$v; break; fi
	done
fi
NDK_VER="${ANDROID_NDK_VERSION:?no complete NDK found in $ANDROID_HOME/ndk}"
python3 - "$SRC/platform/android/detect.py" "$NDK_VER" <<'PY'
import re, sys
p, v = sys.argv[1], sys.argv[2]
s = open(p).read()
s2 = re.sub(r'(def get_ndk_version\(\):\n    return )"[^"]*"', r'\g<1>"%s"' % v, s)
assert 'return "%s"' % v in s2, "could not pin the NDK version"
open(p, "w").write(s2)
PY
echo "Building with NDK $NDK_VER"
JOBS="${JOBS:-$(sysctl -n hw.ncpu)}"
for arch in arm64 arm32; do
	( cd "$SRC" && ANDROID_HOME="$ANDROID_HOME" "$SCONS" -j"$JOBS" platform=android target=template_release profile="$PROFILE" arch=$arch )
done
OUT="$SRC/platform/android/java/lib/libs/release"
W="$(mktemp -d)"
cp "$AAR" "$W/engine.aar"
[ -f "$AAR.stock" ] || cp "$AAR" "$AAR.stock"   # keep the official engine to switch back
mkdir -p "$W/jni/arm64-v8a" "$W/jni/armeabi-v7a"
cp "$OUT/arm64-v8a/libgodot_android.so" "$W/jni/arm64-v8a/"
cp "$OUT/armeabi-v7a/libgodot_android.so" "$W/jni/armeabi-v7a/"
# libc++_shared from the same NDK as the engine
cp "$OUT/arm64-v8a/libc++_shared.so" "$W/jni/arm64-v8a/" 2>/dev/null || true
cp "$OUT/armeabi-v7a/libc++_shared.so" "$W/jni/armeabi-v7a/" 2>/dev/null || true
# the release presets ship only arm64 + armv7: drop the stock x86 engines from the aar
( cd "$W" && zip -q -d engine.aar 'jni/x86/*' 'jni/x86_64/*' >/dev/null 2>&1 || true
  zip -q engine.aar jni/*/*.so )
cp "$W/engine.aar" "$AAR"
rm -rf "$W"
ls -la "$OUT"/*/libgodot_android.so "$AAR"
echo "Trimmed engine installed. Restore the official one with: cp \"$AAR.stock\" \"$AAR\""
