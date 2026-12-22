#!/bin/sh
# App Store görsellerini çeker: scripts/store-screenshots.sh "iPhone 17" build/store/orta [light|dark]
# Orta boy ekran 1206x2622 olmalı (iPhone 17), büyük ekran isteğe bağlı.
set -e
cd "$(dirname "$0")/.."
device=${1:-iPhone 17}
out=${2:-build/store/orta}
result=build/shots.xcresult

rm -rf "$result" "$out"
mkdir -p "$out"
xcrun simctl bootstatus "$device" -b >/dev/null
xcrun simctl ui "$device" appearance "${3:-light}"
xcrun simctl status_bar "$device" override --time 9:41 --batteryState charged --batteryLevel 100 \
  --cellularBars 4 --wifiBars 3 --operatorName ""

TEST_RUNNER_KODCA_SCREENSHOTS=1 xcodebuild test -project Kodca.xcodeproj -scheme Kodca \
  -destination "platform=iOS Simulator,name=$device" -derivedDataPath build/shots-dd \
  -parallel-testing-enabled NO \
  -only-testing:KodcaUITests/StoreScreenshots -resultBundlePath "$result" -quiet

xcrun xcresulttool export attachments --path "$result" --output-path "$out/ham"
python3 - "$out" <<'PY'
import json, pathlib, shutil, sys
out = pathlib.Path(sys.argv[1])
for test in json.loads((out / "ham/manifest.json").read_text()):
    for shot in test["attachments"]:
        name = shot["suggestedHumanReadableName"].split("_")[0]
        # App Store saydam görsel kabul etmiyor; JPEG'de saydamlık yok.
        shutil.copy(out / "ham" / shot["exportedFileName"], out / f"{name}.png")
shutil.rmtree(out / "ham")
PY
for shot in "$out"/*.png; do
  sips -s format jpeg -s formatOptions 95 "$shot" --out "${shot%.png}.jpg" >/dev/null
  rm "$shot"
done
xcrun simctl status_bar "$device" clear
sips -g pixelWidth -g pixelHeight "$out/1-bugun.jpg"
