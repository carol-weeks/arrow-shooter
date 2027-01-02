# Arrow Shooter

**Arrow Shooter** is an accessible, sound-first 2D directional bug-shooting game for **Windows**, **Linux and Sona**, and **Android**, built with **NVGT (NonVisual Gaming Toolkit)** and designed for blind and sighted players.

## Features

- Version 1.10.0: voice prompts while you play, spoken by a recorded Piper voice ("Wasp, left!", waves, items, health), with a setting for the Piper voice, your screen reader, or off (O during a game). A warning sound of its own for each kind of bug coming at you, a danger tick when one is very close, clearer bug sounds, and louder footsteps.
- Version 1.9.0: touch screens on laptops and desktops. Once you touch the screen, an arrow pad (walk) and buttons (Shoot, Bomb, Reload, Heli, Get out, Pause) appear beside the garden; tap or hold the garden to aim and shoot there; tap menu items. Settings, Touch Screen, can switch to phone-style gestures or off.
- Version 1.8.0: arrow helicopters. Press E to launch one; it circles you and shoots the nearest bug by itself for 15 seconds, then flies home. Start with 1 (2 on Easy), carry up to 3, two can fly at once; Helicopter Crates and Swarm Queens give more.
- Version 1.7.0: vehicles. A Ride-on Mower (squashes bugs, 4 armor) or a Go-Kart (very fast, bumps bugs away, 2 armor) parks in the garden every third wave. Walk onto it to drive; bugs hit the vehicle instead of you; V gets out; fuel and armor run out.
- Version 1.6.0: pictures of the garden, bugs, arrows and menus; mouse aiming and shooting for sighted players; reloadable arrows (R); harder waves with faster, tougher bugs and dashing wasps. The score key moved from S to G, and R now reloads (radar is Space).
- Version 1.5.1: every sound is 24-bit, 48,000 Hz, stereo WAV.

- **Pure arrow-key, Enter, and Arrow Bomb gameplay**: Move and aim Up, Down, Left, or Right with the arrow keys, hold Shift + Arrow to turn in place, press or hold Enter to shoot triple high-power arrows at double-time speed, and press B, F, or Ctrl + Enter to launch explosive Arrow Bombs.
- **3D HRTF and 2D spatial audio**: Every bug buzzes, clicks, or rumbles in real time around you on a 21x21 garden grid, with distinct sounds for footsteps, fence bumps, bowstring release, arrow flight, arrow bombs and explosions, hits, splats, power-ups, boosts, radar pings, and wave fanfares.
- **Target alignment tick**: Optional gentle harmonic tick alerts you when a bug is lined up straight in front of your bow, rising in pitch as the bug gets closer.
- **5 Bug types and Boss waves**: Beetles, Flies, Wasps, Armored Tank Beetles, and the Swarm Queen Boss on every 5th wave.
- **In-game items, power-ups, and 4 modes**: Health Potion, Medkit, Arrow Bomb Crate, Rapid Quiver, Piercing Arrows, and Power Boost (double damage, arrow speed, score, and faster movement) across Easy, Normal, Hard, and Practice Arena modes.
- **Full screen reader support on every system**: Speaks menus, status checks, radar distances, and wave announcements through NVDA (or JAWS, Narrator) on Windows, Linda (or Orca) on Sona and Linux, and TalkBack on Android. Falls back to SAPI, speech-dispatcher, or the phone's voice when no screen reader runs. On Android the game detects TalkBack every second, queues startup and menu speech without cutting off, adapts tap and compound-swipe gestures for TalkBack, and fires full double-time bursts on every tap. Plus an interactive **Learn Game Sounds** menu.
- **Touch gestures**: With TalkBack on, double tap to select or fire a double-time burst, double tap and hold then swipe to move, and use compound swipes (up-down for Arrow Bombs, down-up for items, left-right for health, right-left for score). Pause TalkBack for instant 1/2/3-finger gestures. See README.txt for the full list.
- **Spoken power-ups and items**: When an item appears the game says what it is and where. Press Q to hear it again.

## Controls

- **Arrow keys (Up, Down, Left, Right)**: Walk in that direction and aim your bow.
- **Shift + Arrow key**: Turn in place without stepping.
- **Enter**: Shoot three high-speed, high-power arrows side by side at double time; hold Enter to fire even faster.
- **B, F, or Ctrl + Enter**: Launch an explosive Arrow Bomb (4.5-step blast radius).
- **W, A, S, D**: Walk, like the arrow keys. With mouse aiming, the bow keeps pointing at the mouse.
- **R**: Reload the quiver (36 arrows, 45 on Easy, 30 on Hard; each shot uses 3). An empty quiver reloads by itself.
- **Mouse**: point to aim at any angle, left click to shoot (hold to keep shooting), right click for an arrow bomb, middle click to reload. Menus can be clicked; right click goes back. The mouse only takes over after a clear move or click. Off switch in Settings.
- **E**: Launch an arrow helicopter that circles you and shoots bugs by itself for 15 seconds.
- **V**: Get out of a vehicle (Ride-on Mower or Go-Kart). Walk onto a parked one to drive it.
- **Space**: Radar ping (plays a ping from the nearest bug, speaks where it is, and how many bugs are in the garden).
- **Q**: Speak where the nearest item or power-up is and how long it stays.
- **C / H / G**: Speak Coordinates and facing / Health, bombs, arrows, and power-ups / Score, wave, and combo.
- **O**: Voice prompts: Piper voice, screen reader, or off.
- **T**: Toggle target alignment tick.
- **Tab**: Toggle 3D HRTF headphone mode.
- **Minus / Equals (or Page Down / Page Up)**: Adjust master volume.
- **P or Escape**: Pause / Pause menu.

## Installing

- **Windows**: download `ArrowShooter-Windows.zip` from the latest GitHub Release, extract it, and run `ArrowShooter.exe`. NVDA reads the game.
- **Android**: download `ArrowShooter.apk` from the latest release and open it to install. TalkBack reads the game seamlessly without cutting off announcements, a single TalkBack double-tap selects menu items or fires a double-time burst, and TalkBack-safe compound swipes launch Arrow Bombs and check items or status. The phone's own voice takes over within 1 second if TalkBack is off or paused.
- **Sona**: run `sona/install-local.sh` in this folder. Arrow Shooter appears in the menu under Games, and Linda reads it.
- **Other Linux**: download `ArrowShooter-Linux.tar.gz`, extract it, and run `./ArrowShooter`. On NixOS, use `nix-build` instead.

## Building from Source

Requires **NVGT 0.90** (`https://nvgt.dev`).

```bash
# Run automated logic tests
nvgt tests/test_game_logic.nvgt
nvgt tests/test_touch_screen.nvgt

# Compile the Windows, Linux and Android versions
nvgt -c -pwindows arrow_shooter.nvgt
nvgt -c -plinux arrow_shooter.nvgt
nvgt -c -pandroid arrow_shooter.nvgt   # needs the Android SDK (ANDROID_HOME)

# Check the pictures and the mouse: clicks a menu item, aims and shoots with
# the mouse, reloads, and saves pictures in tests/shots/ (private test setup)
nix-shell -p 'python3.withPackages(p:[p.pygobject3])' dbus xvfb pulseaudio xdotool speechd imagemagick --run tests/linux_mouse_check.sh

# Check that the Linux build speaks through Linda's speak service
# (private test setup: nothing reaches your screen, speakers or screen reader)
nix-build
nix-shell -p 'python3.withPackages(p:[p.pygobject3])' dbus xvfb pulseaudio xdotool speechd --run tests/linux_speech_check.sh
```

Note for Android: NVGT 0.90 passes an empty argument to `aapt2`, which then fails with "failed to open file". Put a small `aapt2` in front of the real one that drops empty arguments.

The Linux download is NVGT's bundle plus the license and the Nix files for NixOS and Sona: `scripts/make-linux-download.sh ArrowShooter.tar.gz dist/ArrowShooter-Linux.tar.gz`. Put its checksum (`nix hash file`) in `sona/package.nix`.

`tests/linux_voice_check.sh` plays the game in a private hidden setup, records it, and checks the voice prompts. `tests/distro-test.sh` installs the download in a container (Debian, Ubuntu, Fedora, Arch, NixOS) and checks that the game opens.

To regenerate the 58 synthesized WAV sound files (24-bit, 48 kHz, stereo) using Python 3, or only some of them by name:

```bash
python3 tools/generate_sounds.py
python3 tools/generate_sounds.py reload_start.wav bug_dash.wav
```

The 163 voice recordings in `sounds/voice/` are made with [Piper](https://github.com/OHF-Voice/piper1-gpl) and its Kristin voice, which is trained on public domain recordings. To make them again:

```bash
nix-shell -p piper-tts 'python3.withPackages(p:[p.numpy p.scipy p.soundfile])' --run 'python3 tools/make_voice.py en_US-kristin-medium.onnx'
```

The on-screen text uses the DejaVu Sans font, in `fonts/` with its license (`fonts/DejaVu-LICENSE.txt`).

## License

Developers: Carol and Josh (jhdrummer3). Copyright (C) 2026 Carol and Josh (jhdrummer3).

GNU Affero General Public License v3.0 (AGPL-3.0). See [LICENSE](LICENSE).
