#!/usr/bin/env bash
# Builds bin/StartIoAds.aar from android/src without a full Gradle project:
# javac against android.jar + Godot lib + Start.io SDK classes, then zip AAR.
set -euo pipefail
cd "$(dirname "$0")"
TOOLS="$HOME/workspace/tools"
export JAVA_HOME="$TOOLS/jdk"
export PATH="$JAVA_HOME/bin:$PATH"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

# Start.io SDK classes (compile-time only; runtime dep comes from Maven)
python3 - "$WORK" <<'PYEOF'
import sys, urllib.request, zipfile, io, os
work = sys.argv[1]
url = "https://repo.maven.apache.org/maven2/com/startapp/inapp-sdk/5.5.2/inapp-sdk-5.5.2.aar"
data = urllib.request.urlopen(url, timeout=60).read()
with zipfile.ZipFile(io.BytesIO(data)) as z:
    open(os.path.join(work, "startapp-classes.jar"), "wb").write(z.read("classes.jar"))
print("startapp classes.jar fetched")
PYEOF

# Godot plugin API classes from the project's gradle template
unzip -o -q ../../../android/build/libs/release/godot-lib.template_release.aar classes.jar -d "$WORK/godot"
ANDROID_JAR="$TOOLS/android-sdk/platforms/android-36/android.jar"

mkdir -p "$WORK/classes"
javac -source 17 -target 17 \
  -cp "$ANDROID_JAR:$WORK/godot/classes.jar:$WORK/startapp-classes.jar" \
  -d "$WORK/classes" \
  src/com/sanctuary/ads/StartIoAdsPlugin.java

(cd "$WORK/classes" && jar cf "$WORK/classes.jar" .)
mkdir -p ../bin "$WORK/aar"
cp AndroidManifest.xml "$WORK/aar/"
cp "$WORK/classes.jar" "$WORK/aar/"
touch "$WORK/aar/R.txt"
printf -- '-keep class com.sanctuary.ads.** { *; }\n-keep class com.startapp.** { *; }\n' > "$WORK/aar/proguard.txt"
(cd "$WORK/aar" && zip -qr "$OLDPWD/../bin/StartIoAds.aar" AndroidManifest.xml classes.jar R.txt proguard.txt)
echo "Built ../bin/StartIoAds.aar"
unzip -l ../bin/StartIoAds.aar
