#!/usr/bin/env bash
# Device test for the Android home screen widget (run after the app test, on
# the emulator, with the debug build installed). Shows the widget in the
# debug-only WidgetPreviewActivity, screenshots it, presses "next" and checks
# the widget moved on.
set -euo pipefail
PKG=com.quran.reader.quran_app
OUT=screenshots/widget
mkdir -p "$OUT"

# The slow emulator's launcher sometimes shows "isn't responding" on top.
dismiss_anr() {
  adb shell uiautomator dump /sdcard/ui.xml >/dev/null
  if adb shell cat /sdcard/ui.xml | grep -q "responding"; then
    adb shell cat /sdcard/ui.xml | python3 -c "
import re, sys
m = re.search(r'text=\"Wait\"[^>]*bounds=\"\[(\d+),(\d+)\]\[(\d+),(\d+)\]\"', sys.stdin.read())
if m:
    x1, y1, x2, y2 = map(int, m.groups()); print((x1 + x2) // 2, (y1 + y2) // 2)" | xargs -r adb shell input tap
    sleep 2
  fi
}
prefs() { adb shell run-as "$PKG" cat shared_prefs/MushafWidget.xml; }
shot() { adb exec-out screencap -p > "$OUT/$1.png"; }
tap_text() {
  dismiss_anr
  adb shell uiautomator dump /sdcard/ui.xml >/dev/null
  local bounds
  bounds=$(adb shell cat /sdcard/ui.xml | python3 -c "
import re, sys
xml = sys.stdin.read()
m = re.search(r'text=\"$1\"[^>]*bounds=\"\[(\d+),(\d+)\]\[(\d+),(\d+)\]\"', xml)
if not m: sys.exit('no element with text $1')
x1, y1, x2, y2 = map(int, m.groups())
print((x1 + x2) // 2, (y1 + y2) // 2)")
  adb shell input tap $bounds
}

# flutter drive leaves its own build behind, which runs the app test again on
# every launch: install the real app, and run it once so the widget gets its page.
adb uninstall "$PKG" >/dev/null 2>&1 || true
flutter build apk --debug
adb install -r build/app/outputs/flutter-apk/app-debug.apk
adb shell am start -W -n "$PKG/.MainActivity"
sleep 8
adb shell am force-stop "$PKG"
adb shell am start -W -n "$PKG/.WidgetPreviewActivity"
sleep 3
dismiss_anr
sleep 3
shot 01_widget
echo "== before =="; prefs | tee "$OUT/prefs_before.xml"

tap_text 'التالي ←'
sleep 2
shot 02_widget_next
echo "== after next =="; prefs | tee "$OUT/prefs_after.xml"
grep -q 'name="movedAt"' "$OUT/prefs_after.xml" || { echo "::error::next did not move the widget"; exit 1; }
grep -q 'name="part" value="1"' "$OUT/prefs_after.xml" || { echo "::error::expected part 1 after next"; exit 1; }

# Opening the app follows the page reached on the widget.
for _ in 1 2 3 4 5 6 7; do tap_text 'التالي ←'; sleep 1; done
shot 03_widget_next_page
PAGE=$(prefs | sed -n 's/.*name="page" value="\([0-9]*\)".*/\1/p')
echo "widget page: $PAGE"
adb shell am start -W -n "$PKG/.MainActivity"
app_page() {
  adb shell run-as "$PKG" cat shared_prefs/FlutterSharedPreferences.xml |
    sed -n 's/.*name="flutter.reader.lastPage" value="\([0-9]*\)".*/\1/p'
}
for _ in $(seq 20); do [ "$(app_page)" = "$PAGE" ] && break; sleep 2; done
sleep 4
shot 04_app_opened
echo "app page: $(app_page)"
[ "$PAGE" -gt 1 ] && [ "$(app_page)" = "$PAGE" ] || { echo "::error::the app did not open at the widget's page $PAGE"; exit 1; }

# The end of Al-Baqara: a verse number of three digits (286).
adb shell am force-stop "$PKG"
adb shell "run-as $PKG sed -i -e 's/name=\"page\" value=\"[0-9]*\"/name=\"page\" value=\"49\"/' -e 's/name=\"part\" value=\"[0-9]*\"/name=\"part\" value=\"5\"/' shared_prefs/MushafWidget.xml"
adb shell am start -W -n "$PKG/.WidgetPreviewActivity"
sleep 5
dismiss_anr
shot 05_widget_verse_286
