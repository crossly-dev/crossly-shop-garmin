#!/bin/bash
# Runs the app in the Connect IQ simulator and saves a screenshot of each screen to bin/screens/.
# Two builds per device: the demo build (the api contract's busy example, no network) for the glance, Today, the
# sections, Orders, an order, Offers, an offer, Price drops and a price drop, and the normal build with no token for
# the Not connected state. Fails when the app crashes in the simulator.
# Runs inside the CI image as root: it installs the screenshot tools (xdotool, ImageMagick) with apt first.
#
#   docker run --rm --entrypoint /bin/bash -v "$PWD:/app" -w /app ghcr.io/matco/connectiq-tester:v2.11.0 scripts/screens.sh
set -uo pipefail

DEVICES=${SCREEN_DEVICES:-"fenix7 venu3 venusq2 fr255s"}
TYPECHECK=${TYPECHECK:-2}
OUT=bin/screens
mkdir -p "$OUT" bin/logs

echo "::group::Install screenshot tools"
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq > /dev/null 2>&1
apt-get install -y -qq --no-install-recommends xdotool imagemagick > /dev/null 2>&1 || { echo "::error::could not install xdotool and imagemagick"; exit 1; }
echo "::endgroup::"

openssl genrsa -out /tmp/developer_key.pem 4096 2>/dev/null
openssl pkcs8 -topk8 -inform PEM -outform DER -in /tmp/developer_key.pem -out /tmp/developer_key.der -nocrypt

export DISPLAY=:1
Xvfb "$DISPLAY" -screen 0 1280x1024x24 > /dev/null 2>&1 &
trap 'kill $(jobs -p) 2>/dev/null' EXIT
sleep 2

crashed=0

shot() {
  local file=$1
  local window
  window=$(xdotool search --name "CIQ Simulator" 2>/dev/null | head -1)
  if [[ -n "$window" ]]; then
    import -window "$window" "$file" 2>/dev/null || import -window root "$file"
  else
    import -window root "$file"
  fi
}

# The simulator draws the device image, unscaled, under a menu bar of this height.
MENU_BAR=${MENU_BAR:-26}

# click <device> <name>: clicks the named point of the device (a hardware button by its behavior or id, "screen"
# for a tap in the middle of the display, "glance" for a tap on the glance). Returns 1 when the device has no
# such point. See scripts/sim_points.py.
click() {
  local device=$1 name=$2 window point x y
  window=$(xdotool search --name "CIQ Simulator" 2>/dev/null | head -1)
  if [[ "$name" == swipe || "$name" == swipedown ]]; then
    # A swipe on the display: press, drag in small steps, release. "swipe" goes up, "swipedown" goes down.
    local from to fx fy tx ty step
    from=$(python3 scripts/sim_points.py "$device" | awk '$1 == "swipefrom" { print $2, $3; exit }')
    to=$(python3 scripts/sim_points.py "$device" | awk '$1 == "swipeto" { print $2, $3; exit }')
    if [[ "$name" == swipedown ]]; then
      step=$from; from=$to; to=$step
    fi
    [[ -n "$from" && -n "$to" ]] || return 1
    read -r fx fy <<< "$from"
    read -r tx ty <<< "$to"
    xdotool mousemove --window "$window" "$fx" "$((fy + MENU_BAR))" mousedown 1
    for step in 1 2 3 4 5 6 7 8; do
      xdotool mousemove --window "$window" "$fx" "$((fy + MENU_BAR + (ty - fy) * step / 8))"
      sleep 0.05
    done
    xdotool mouseup 1
    sleep 3
    return 0
  fi
  point=$(python3 scripts/sim_points.py "$device" | awk -v n="$name" '$1 == n { print $2, $3; exit }')
  [[ -n "$point" ]] || return 1
  read -r x y <<< "$point"
  xdotool mousemove --window "$window" "$x" "$((y + MENU_BAR))" click 1
  sleep 3
}

# run <device> <variant> <jungle> <steps...>: starts the simulator with that build, takes a screenshot at the start
# (the glance) and one after each step. A step is a list of point names separated by commas: they are tried in
# order until the picture changes, so one script drives button watches and touch watches.
run() {
  local device=$1 variant=$2 jungle=$3
  shift 3
  local prg="bin/screens-$variant-$device.prg" log="bin/logs/screens-$variant-$device.txt"
  monkeyc -f "$jungle" -d "$device" -o "$prg" -y /tmp/developer_key.der -l "$TYPECHECK" > "bin/logs/screens-build-$variant-$device.log" 2>&1 \
    || { cat "bin/logs/screens-build-$variant-$device.log"; echo "::error::$variant build failed for $device"; exit 1; }
  simulator > /dev/null 2>&1 &
  local simulator_pid=$!
  sleep 8
  timeout 600 monkeydo "$prg" "$device" > "$log" 2>&1 &
  local run_pid=$!
  sleep 12
  local step=1 previous="$OUT/$device-$variant-1.png" current used
  shot "$previous"
  for names in "$@"; do
    step=$((step + 1))
    current="$OUT/$device-$variant-$step.png"
    used=none
    for name in ${names//,/ }; do
      click "$device" "$name" || continue
      shot "$current"
      used=$name
      cmp -s "$previous" "$current" || break
    done
    echo "$device $variant step $step: $names -> $used$(cmp -s "$previous" "$current" && echo ' (picture unchanged)')"
    [[ -f "$current" ]] && previous=$current
  done
  kill "$run_pid" "$simulator_pid" 2>/dev/null
  wait "$run_pid" "$simulator_pid" 2>/dev/null
  sleep 2
  echo "::group::Simulator output: $variant on $device"
  cat "$log"
  echo "::endgroup::"
  if grep -qiE 'Unhandled Exception|Error: |Out Of Memory|Stack Overflow|Symbol Not Found|Illegal' "$log"; then
    echo "::error::the $variant build crashed on $device"
    crashed=1
  fi
  rm -f "$prg" "$prg.debug.xml"
}

# The simulator starts an app with a glance in the glance list. Down gives the glance the focus on a button watch,
# then Select (or a tap on the glance) opens the app.
FOCUS=nextPage,down
OPEN=onSelect,glance,screen
SELECT=onSelect,screen
BACK=onBack,esc,back
# Down a row: the Down button on a button watch, a swipe up on a touch-only watch.
DOWN=nextPage,down,swipe
# Refresh on Today: the Up button on a button watch, a swipe down on a touch-only watch. In the demo build each
# refresh moves to the next example answer (see demo/DemoOn.mc).
REFRESH=previousPage,up,swipedown

for device in $DEVICES; do
  echo "::group::Click points on $device"; python3 scripts/sim_points.py "$device"; echo "::endgroup::"
  # The busy account: 1 the glance, 2 focus, 3 open (Today), 4 Select (the sections), 5 Select (Orders),
  # 6 Select (an order), 7 Down, 8 Back, 9 Back (the sections), 10 Down, 11 Select (Offers), 12 Select (an offer),
  # 13 Back, 14 Back, 15 Down, 16 Select (Price drops), 17 Select (a price drop), 18 Back, 19 Back, 20 Back (Today).
  # 21 Refresh: a failed load, Today says "Not updated".
  # 22 Refresh: a token with one permission, 23 Select (the sections), 24 Down, 25 Select (a list it may not read),
  # 26 Back, 27 Back (Today).
  # 28 Refresh: an empty account, 29 Select (the sections), 30 Select (an empty list).
  run "$device" demo monkey.demo.jungle "$FOCUS" "$OPEN" "$SELECT" "$SELECT" "$SELECT" "$DOWN" "$BACK" "$BACK" \
    "$DOWN" "$SELECT" "$SELECT" "$BACK" "$BACK" "$DOWN" "$SELECT" "$SELECT" "$BACK" "$BACK" "$BACK" \
    "$REFRESH" \
    "$REFRESH" "$SELECT" "$DOWN" "$SELECT" "$BACK" "$BACK" \
    "$REFRESH" "$SELECT" "$SELECT"
  # No token: the glance, focus, open (Not connected).
  run "$device" live monkey.jungle "$FOCUS" "$OPEN"
done

# Store pictures: the device picture cut out of each demo capture (the window's 1 px sides, its menu bar and its
# 23 px status bar removed, the black strip a narrow watch leaves in the window trimmed), saved with a 256 colour
# palette to stay under the store's size limit. Nothing is drawn.
STATUS_BAR=${STATUS_BAR:-23}
mkdir -p "$OUT/store"
for file in "$OUT"/*-demo-*.png; do
  convert "$file" -shave 1x0 -gravity North -chop "0x$MENU_BAR" -gravity South -chop "0x$STATUS_BAR" +repage \
    -bordercolor black -border 1 -trim +repage -colors 256 "PNG8:$OUT/store/$(basename "$file")" || echo "::warning::could not cut the store picture out of $file"
done

chmod -R a+rwX bin
ls -la "$OUT"
exit $crashed
