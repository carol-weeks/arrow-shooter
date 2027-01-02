#!/usr/bin/env bash
# SPDX-License-Identifier: AGPL-3.0-or-later
# Developers: Carol and Josh (jhdrummer3). Copyright (C) 2027 Carol and Josh (jhdrummer3).
# Turns NVGT's Linux bundle into the release download, by adding the license and the Nix files that
# let the installer set the game up on NixOS and Sona.
#   scripts/make-linux-download.sh ArrowShooter.tar.gz OUT/ArrowShooter-Linux.tar.gz
set -euo pipefail
HERE=$(cd "$(dirname "$0")/.." && pwd)
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
tar xzf "$1" -C "$T"
mkdir -p "$T/sona"
cp "$HERE/LICENSE" "$T/"
cp "$HERE/sona/arrow-shooter.desktop" "$T/sona/"
# The checksum in package.nix is the one of this download itself, so it is left out here (and not used).
sed 's|hash = "sha256-[^"]*"|hash = lib.fakeHash|' "$HERE/sona/package.nix" > "$T/sona/package.nix"
cat > "$T/default.nix" <<'N'
# nix-build: sets up the Arrow Shooter in this folder for NixOS and Sona.
{ pkgs ? import <nixpkgs> {} }: pkgs.callPackage ./sona/package.nix { bundle = ./.; }
N
chmod -x "$T"/default.nix "$T"/sona/* "$T"/LICENSE "$T"/README.txt; chmod +x "$T/ArrowShooter"
(cd "$T" && tar czf - --owner=0 --group=0 *) > "$2"
