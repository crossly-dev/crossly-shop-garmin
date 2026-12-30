#!/bin/bash
# Builds and tests the app with the Connect IQ SDK. Meant to run inside the image ghcr.io/matco/connectiq-tester
# (SDK, device files, fonts and simulator; no Garmin login needed):
#
#   docker run --rm --entrypoint /bin/bash -v "$PWD:/app" -w /app ghcr.io/matco/connectiq-tester:v2.11.0 scripts/ci.sh
#
# Environment:
#   MODE=ci (default)   check devices, compile for the build devices, run the unit tests in the simulator on the
#                       test devices, build the demo variant and the store package (.iq, every supported device)
#   MODE=release        check devices and build the store package only
#   KEY_PATH            developer key (DER). Without it a throwaway key is generated, which is fine for CI.
#   VERSION             names the package: bin/crossly-shop-garmin-<VERSION>.iq (default "dev")
#   TYPECHECK           monkeyc type check level, 0 to 3 (default 2)
#   BUILD_DEVICES, TEST_DEVICES   space separated device ids
set -uo pipefail

MODE=${MODE:-ci}
VERSION=${VERSION:-dev}
TYPECHECK=${TYPECHECK:-2}
BUILD_DEVICES=${BUILD_DEVICES:-"fenix7 venu3 venusq2 fr255s"}
TEST_DEVICES=${TEST_DEVICES:-"fenix7 venu3 venusq2"}

mkdir -p bin/logs
SUMMARY=bin/summary.md
: > "$SUMMARY"

note() { echo "$1" | tee -a "$SUMMARY"; }
group() { echo "::group::$1"; }
endgroup() { echo "::endgroup::"; }
fail() { echo "::error::$1"; echo "FAILED: $1" >> "$SUMMARY"; exit 1; }

trap 'kill $(jobs -p) 2>/dev/null' EXIT

# --- developer key -----------------------------------------------------------------------------------------------
KEY=${KEY_PATH:-}
if [[ -z "$KEY" ]]; then
  group "Generate a throwaway developer key"
  openssl genrsa -out /tmp/developer_key.pem 4096 2>/dev/null \
    && openssl pkcs8 -topk8 -inform PEM -outform DER -in /tmp/developer_key.pem -out /tmp/developer_key.der -nocrypt \
    || fail "could not generate a developer key"
  KEY=/tmp/developer_key.der
  endgroup
fi
[[ -s "$KEY" ]] || fail "developer key not found at $KEY"

# --- compiler wrapper: errors fail, and so does every warning that is not in scripts/allowed-warnings.txt ------------
compile() {
  local name=$1 output=$2
  shift 2
  local log="bin/logs/$name.log"
  group "monkeyc: $name"
  rm -f "$output"
  monkeyc "$@" -o "$output" -y "$KEY" -w -l "$TYPECHECK" > "$log" 2>&1
  local status=$?
  cat "$log"
  endgroup
  if [[ $status -ne 0 || ! -s "$output" ]]; then
    fail "$name: the compiler failed (exit $status)"
  fi
  local warnings
  warnings=$(grep -E '^WARNING' "$log" | grep -vE -f <(grep -vE '^\s*(#|$)' scripts/allowed-warnings.txt; echo '^$') || true)
  if [[ -n "$warnings" ]]; then
    echo "$warnings"
    fail "$name: $(echo "$warnings" | wc -l) compiler warning(s). Fix them, or allow them in scripts/allowed-warnings.txt"
  fi
}

note "## Connect IQ build"
note ""
note "SDK $(cat /connectiq/bin/version.txt 2>/dev/null || echo unknown), type check level $TYPECHECK, mode $MODE."
note ""

# --- supported devices against the SDK's device files -------------------------------------------------------------
group "Check supported devices"
python3 scripts/check_devices.py > bin/logs/devices.md || { cat bin/logs/devices.md; fail "device check failed"; }
tail -1 bin/logs/devices.md
endgroup

if [[ "$MODE" == "ci" ]]; then
  # --- one .prg per build device ----------------------------------------------------------------------------------
  for device in $BUILD_DEVICES; do
    compile "build-$device" "bin/crossly-shop-$device.prg" -f monkey.jungle -d "$device"
    note "- Compiled \`crossly-shop-$device.prg\` ($(stat -c %s "bin/crossly-shop-$device.prg") bytes)"
  done

  # --- the demo variant must keep compiling (it is how screenshots are made) ----------------------------------------
  first=${BUILD_DEVICES%% *}
  compile "demo-$first" "bin/crossly-shop-demo-$first.prg" -f monkey.demo.jungle -d "$first"
  note "- Compiled the demo variant for $first"

  # --- unit tests in the simulator ----------------------------------------------------------------------------------
  expected=$(cat tests/*.mc | grep -c '^(:test)')
  export DISPLAY=:1
  Xvfb "$DISPLAY" -screen 0 1280x1024x24 > /dev/null 2>&1 &
  sleep 2
  note ""
  note "| Unit tests on | Result |"
  note "| --- | --- |"
  for device in $TEST_DEVICES; do
    compile "test-$device" "bin/test-$device.prg" -f monkey.test.jungle -d "$device" -t
    group "Unit tests on $device"
    simulator > "bin/logs/simulator-$device.log" 2>&1 &
    simulator_pid=$!
    sleep 8
    result="bin/logs/test-$device.txt"
    # monkeydo's exit code is not reliable for test runs: the verdict is read from its output.
    timeout 300 monkeydo "bin/test-$device.prg" "$device" -t > "$result" 2>&1
    cat "$result"
    kill "$simulator_pid" 2>/dev/null
    wait "$simulator_pid" 2>/dev/null
    sleep 2
    endgroup
    ran=$(grep -oE '^Ran [0-9]+ tests?' "$result" | grep -oE '[0-9]+' | tail -1)
    verdict=$(grep -E '^(PASSED|FAILED)' "$result" | tail -1)
    if [[ "$verdict" != PASSED* ]]; then
      note "| $device | failed: ${verdict:-no result} |"
      fail "unit tests failed on $device: ${verdict:-the simulator gave no result}"
    fi
    if [[ "${ran:-0}" -ne "$expected" ]]; then
      note "| $device | ran ${ran:-0} of $expected |"
      fail "unit tests on $device: ran ${ran:-0} tests, expected $expected"
    fi
    note "| $device | $ran tests, $verdict |"
    rm -f "bin/test-$device.prg" "bin/test-$device.prg.debug.xml"
  done
  note ""
fi

# --- the store package: one .iq with a build for every supported device ----------------------------------------------
package="bin/crossly-shop-garmin-$VERSION.iq"
compile "package" "$package" -f monkey.jungle -e -r
note "- Packaged \`$(basename "$package")\` for $(grep -c '<iq:product ' manifest.xml) devices ($(stat -c %s "$package") bytes)"
if [[ -z "${KEY_PATH:-}" ]]; then
  note "- Signed with a throwaway key: fine for a look in the simulator, not for the Connect IQ Store."
fi

note ""
note "<details><summary>Supported devices (from the SDK's device files)</summary>"
note ""
cat bin/logs/devices.md >> "$SUMMARY"
note ""
note "</details>"
# Files written here belong to root inside the container: make them readable for the next workflow steps.
chmod -R a+rwX bin
echo "Done."
