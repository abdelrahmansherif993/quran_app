#!/usr/bin/env bash
# Runs the app test on the emulator. The Android 15 emulator sometimes drops its
# connection after "All tests passed!", before the screenshots are handed over:
# only then is the test run again (a failed test is never retried).
set -uo pipefail
LOG=$(mktemp)
for try in 1 2 3; do
  flutter drive --driver=test_driver/integration_test.dart \
    --target=integration_test/app_test.dart -d emulator-5554 2>&1 | tee "$LOG" && exit 0
  grep -q "All tests passed!" "$LOG" && grep -q "Service has disappeared" "$LOG" || exit 1
  echo "::warning::the emulator dropped its connection after the tests passed (try $try)"
  adb wait-for-device
  sleep 15
done
exit 1
