#!/usr/bin/env bash
# Developers: Carol and Josh (jhdrummer3). Copyright (C) 2026 Carol and Josh (jhdrummer3).
# Plays the Linux game in a private test setup (own folders, D-Bus session, hidden display, silent
# sound server), records what it would play, and checks the voice prompts: the Piper voice is heard by
# default, O moves them to the screen reader, and O again turns them off.
# Nothing reaches your screen, speakers or the screen reader you are using.
# Run: nix-shell -p 'python3.withPackages(p:[p.pygobject3])' dbus xvfb pulseaudio xdotool speechd --run 'tests/linux_voice_check.sh OUT.wav'
# It tests result/bin/arrow-shooter, so run nix-build first. OUT.wav is the recording: listen to it, or turn it into text.
set -u
HERE=$(cd "$(dirname "$0")/.." && pwd)
GAME=${GAME:-$HERE/result/bin/arrow-shooter}
OUT=${1:?where to write the recording}
if [ -z "${ARROW_PRIVATE:-}" ]; then
  T=$(mktemp -d /tmp/arrowtest.XXXX); mkdir -p "$T/run" "$T/home"; chmod 700 "$T/run"
  unset DISPLAY WAYLAND_DISPLAY DBUS_SESSION_BUS_ADDRESS PULSE_SERVER
  ARROW_PRIVATE=1 XDG_RUNTIME_DIR="$T/run" HOME="$T/home" XDG_CONFIG_HOME="$T/home/.config" XDG_DATA_HOME="$T/home/.local/share" \
    GAME="$GAME" T="$T" dbus-run-session -- "$0" "$OUT"; rc=$?
  rm -rf "$T"; exit $rc
fi
case "$XDG_RUNTIME_DIR" in /tmp/arrowtest.*) ;; *) echo "Not in the private setup, stopping."; exit 1;; esac
LOG=$T/spoken.txt; : > "$LOG"
pulseaudio -n --daemonize=no --exit-idle-time=-1 -L "module-null-sink sink_name=quiet rate=48000" -L module-native-protocol-unix >/dev/null 2>&1 & PA=$!
python3 "$HERE/tests/fake_linda.py" "$LOG" & FL=$!
Xvfb :89 -nolisten tcp >/dev/null 2>&1 & X=$!
sleep 2
export DISPLAY=:89 PULSE_SERVER=unix:$XDG_RUNTIME_DIR/pulse/native
start() { SDL_AUDIODRIVER=pulseaudio "$GAME" >/dev/null 2>&1 & G=$!; sleep 4; xdotool key Return; }
# Each way gets a new game, because nobody defends the player. The choice must also be saved in between.
parec -d quiet.monitor --file-format=wav --rate=48000 --channels=2 "$OUT" & R=$!
start; sleep 13; pactl list short sink-inputs > "$T/inputs.txt"
kill -INT $R; kill $G; sleep 2; echo "--- reader" >> "$LOG"
start; sleep 1; xdotool key o; sleep 12; kill $G; sleep 2; echo "--- off" >> "$LOG"
start; sleep 1; xdotool key o; sleep 1; echo "--- off now" >> "$LOG"; sleep 11
kill $G $FL $X 2>/dev/null; sleep 1; kill -9 $G 2>/dev/null; kill $PA 2>/dev/null
[ -s "$T/inputs.txt" ] || echo "The game played no sound"
part() { sed -n "/^--- $1\$/,/^--- $2\$/p" "$LOG"; }
fail=0; ok() { if [ "$1" = 0 ]; then echo "ok: $2"; else echo "FAILED: $2"; fail=1; fi; }
CALL='SAY: .*\(Beetle\|Fly\|Wasp\) \(Up\|Down\|Left\|Right\)'
sed '/^--- reader$/,$d' "$LOG" | grep -q "$CALL"; ok $((1 - $?)) "with the Piper voice, the screen reader does not say the prompts"
part reader off | grep -q "Voice prompts: On, screen reader"; ok $? "O says what it chose"
part reader off | grep -q "$CALL"; ok $? "the screen reader says what comes at you"
part off "off now" | grep -q "Voice prompts: Off"; ok $? "O turns them off"
sed '1,/^--- off now$/d' "$LOG" | grep -q "$CALL"; ok $((1 - $?)) "off is quiet"
[ $fail = 0 ] && echo "Voice check passed." || cat "$LOG"
exit $fail
