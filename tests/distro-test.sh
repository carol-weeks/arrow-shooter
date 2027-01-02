#!/usr/bin/env bash
# SPDX-License-Identifier: AGPL-3.0-or-later
# Developers: Carol and Josh (jhdrummer3). Copyright (C) 2027 Carol and Josh (jhdrummer3).
# Installs dist/ArrowShooter-Linux.tar.gz with the Linux installer in a private container (rootless Podman),
# as a normal user, and starts the game on a hidden screen with a silent sound server there. Its own window must be there after 8 seconds
# (an error box keeps running too, so running alone proves nothing).
#   nix-shell -p podman --run 'bash tests/distro-test.sh debian:stable'     (or ubuntu, fedora, archlinux, nixos/nix)
set -euo pipefail
cd "$(dirname "$0")/.."
IMG=$1
RUN='Xvfb :5 -screen 0 1024x768x24 -nolisten tcp >/dev/null 2>&1 & 
  export XDG_RUNTIME_DIR=$(mktemp -d); pulseaudio -n --daemonize=no --exit-idle-time=-1 -L module-null-sink -L module-native-protocol-unix >/dev/null 2>&1 &
  sleep 3; export DISPLAY=:5 PULSE_SERVER=unix:$XDG_RUNTIME_DIR/pulse/native
  "$G" >/tmp/out.txt 2>&1 & P=$!; sleep 8
  if kill -0 $P 2>/dev/null && xdotool search --name "^Arrow Shooter" >/dev/null 2>&1; then echo "GAME RUNS"; kill $P; else echo "GAME STOPPED"; cat /tmp/out.txt; fi'
INST='mkdir -p /tmp/x && tar xzf /app/dist/ArrowShooter-Linux.tar.gz -C /tmp/x && APP_SOURCE=/tmp/x bash /app/scripts/linux-installer.sh'
case $IMG in
  nixos/nix*) CMD="export NIX_CONFIG='sandbox = false
filter-syscalls = false'
export NIX_PATH=nixpkgs=https://github.com/NixOS/nixpkgs/archive/nixos-unstable.tar.gz
touch /etc/NIXOS   # the container does not say that it is NixOS
$INST 2>&1 | grep -v '^copying\|^these\|^  /nix\|^building' | tail -5
echo \"menu entry: \$(ls ~/.nix-profile/share/applications)\"
nix-shell -p xvfb xdotool pulseaudio --run 'G=\$HOME/.nix-profile/bin/arrow-shooter; $RUN' 2>&1 | tail -3" ;;
  *) case $IMG in
      debian*|ubuntu*) PREP="export DEBIAN_FRONTEND=noninteractive; apt-get update -qq && apt-get install -y -qq sudo curl xvfb xdotool pulseaudio procps >/dev/null 2>&1" ;;
      fedora*) PREP="dnf install -y -q sudo curl xorg-x11-server-Xvfb xdotool pulseaudio procps-ng findutils tar gzip >/dev/null 2>&1" ;;
      archlinux*) PREP="pacman -Syu --noconfirm --needed sudo curl xorg-server-xvfb xdotool pulseaudio procps-ng >/dev/null 2>&1" ;;
      *) echo "unknown image"; exit 1 ;;
    esac
    CMD="$PREP
useradd -m t; echo 't ALL=(ALL) NOPASSWD: ALL' > /etc/sudoers.d/t
cat > /tmp/go.sh <<'S'
($INST) 2>&1 | grep -E 'Installed|Error|needs|could not' 
echo \"menu entry: \$(ls ~/.local/share/applications)\"
G=\$HOME/.local/bin/arrow-shooter
$RUN
S
su - t -c 'bash /tmp/go.sh'" ;;
esac
OUT=$(podman run --rm -v "$PWD:/app:ro" "docker.io/$([[ $IMG == */* ]] || echo library/)$IMG" bash -c "$CMD" 2>&1 | tail -15) || true
echo "== $IMG"; echo "$OUT"
grep -q "GAME RUNS" <<<"$OUT" || { echo "FAILED on $IMG"; exit 1; }
