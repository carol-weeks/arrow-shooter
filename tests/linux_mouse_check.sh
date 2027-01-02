#!/usr/bin/env bash
# SPDX-License-Identifier: AGPL-3.0-or-later
# Developers: Carol and Josh (jhdrummer3). Copyright (C) 2026 Carol and Josh (jhdrummer3).
# Checks the pictures and the mouse on Linux, in a private test setup: its
# own runtime folder, home, D-Bus session, hidden display (Xvfb :88), silent
# sound server and a stand-in for Linda. Nothing reaches your screen, mouse,
# speakers or the screen reader you are using.
# It clicks "Play Game, Normal" with the mouse, aims and shoots with the
# mouse, reloads with R, launches an arrow helicopter with E, and saves
# pictures in tests/shots/.
# Run: nix-shell -p 'python3.withPackages(p:[p.pygobject3])' dbus xvfb pulseaudio xdotool speechd imagemagick --run tests/linux_mouse_check.sh
# It tests result/bin/arrow-shooter, so run nix-build first.
set -u
HERE=$(cd "$(dirname "$0")/.." && pwd)
GAME=${GAME:-$HERE/result/bin/arrow-shooter}
if [ -z "${ARROW_PRIVATE:-}" ]; then
  T=$(mktemp -d /tmp/arrowtest.XXXX); mkdir -p "$T/run" "$T/home"; chmod 700 "$T/run"
  unset DISPLAY WAYLAND_DISPLAY DBUS_SESSION_BUS_ADDRESS
  ARROW_PRIVATE=1 XDG_RUNTIME_DIR="$T/run" HOME="$T/home" XDG_CONFIG_HOME="$T/home/.config" \
    GAME="$GAME" T="$T" HERE="$HERE" dbus-run-session -- "$0"; rc=$?
  rm -rf "$T"; exit $rc
fi
case "$XDG_RUNTIME_DIR" in /tmp/arrowtest.*) ;; *) echo "Not in the private setup, stopping."; exit 1;; esac
SHOTS=$HERE/tests/shots; mkdir -p "$SHOTS"
LOG=$T/spoken.txt; : > "$LOG"
printf 'pcm.!default { type null }\n' > "$T/asound.conf"; export ALSA_CONFIG_PATH=$T/asound.conf
pulseaudio -n --daemonize=no --exit-idle-time=-1 -L module-null-sink -L module-native-protocol-unix >/dev/null 2>&1 & PA=$!
python3 "$HERE/tests/fake_linda.py" "$LOG" & FL=$!
Xvfb :88 -screen 0 1280x1000x24 -nolisten tcp >/dev/null 2>&1 & XVFB=$!
sleep 2; speech-dispatcher -s -t 0 >/dev/null 2>&1 & SPD=$!; sleep 2
export DISPLAY=:88
"$GAME" >/dev/null 2>&1 & G=$!
sleep 4
WID=$(xdotool search --name "Arrow Shooter" | head -1)
eval "$(xdotool getwindowgeometry --shell "$WID")"   # X, Y, WIDTH, HEIGHT
echo "window at $X,$Y size ${WIDTH}x$HEIGHT"
import -window root "$SHOTS/1-main-menu.png"
# The first menu row starts 100 pixels down; point at it and click.
xdotool mousemove $((X + WIDTH / 2)) $((Y + 115)); sleep 0.5; xdotool click 1
sleep 3
import -window root "$SHOTS/2-game-start.png"
# The prompts are in the recorded voice at first; O hands them to the screen reader, which this test reads.
xdotool key o; sleep 0.5
# Aim up and to the right of the player (garden centre) and shoot.
xdotool mousemove $((X + WIDTH / 2 + 300)) $((Y + 120)); sleep 0.3
for i in 1 2 3; do xdotool click 1; sleep 0.25; done
import -window root "$SHOTS/3-mouse-shooting.png"
xdotool key h; sleep 1
xdotool key r; sleep 0.3
import -window root "$SHOTS/4-reloading.png"
sleep 1.5
xdotool key h; sleep 1
xdotool keydown d; sleep 0.6; xdotool keyup d
xdotool click 3; sleep 0.3
import -window root "$SHOTS/5-bomb.png"
xdotool key c; sleep 1
xdotool key e; sleep 2.5
import -window root "$SHOTS/6-helicopter.png"
xdotool key h; sleep 1
sleep 1; kill $G $FL $SPD 2>/dev/null; sleep 1; kill -9 $G 2>/dev/null; kill $XVFB $PA 2>/dev/null
fail=0
for want in "Play Game, Normal" "Voice prompts: On, screen reader" "33 of 36 arrows\|30 of 36 arrows\|27 of 36 arrows" "Health" "36 of 36 arrows" "facing Up and right" "Arrow helicopter launched" "one flying for"; do
  grep -q "SAY: .*\($want\)" "$LOG" && echo "ok: $want" || { echo "MISSING: $want"; fail=1; }
done
[ $fail = 0 ] && echo "Mouse check passed. Pictures are in tests/shots." || { echo "Mouse check failed. Heard:"; cat "$LOG"; }
exit $fail
