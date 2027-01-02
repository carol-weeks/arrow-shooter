# Arrow Shooter for Sona and other Linux systems, packaged with Nix.
# Uses the ready-built Linux version (ArrowShooter-Linux.tar.gz, made with
# "nvgt -c -plinux arrow_shooter.nvgt"), and gives it the libraries it needs.
# Speech goes to the running screen reader: Linda answers the Orca speak
# service the game uses, and so does Orca. With no screen reader running,
# it speaks through speech-dispatcher.
{ lib, stdenv, fetchurl, makeWrapper, bundle ? null
, dbus, libarchive, libx11, libxext, libxcursor, libxi, libxrandr, libxfixes
, libxscrnsaver, libxrender, libxinerama, libxkbcommon, wayland, libGL
, libpulseaudio, alsa-lib, pipewire, speechd-minimal, udev, libdecor, zlib }:

let
  version = "1.10.0";
  libs = [ dbus.lib libarchive.lib libx11 libxext libxcursor libxi libxrandr
    libxfixes libxscrnsaver libxrender libxinerama libxkbcommon wayland libGL
    libpulseaudio alsa-lib pipewire speechd-minimal udev.out libdecor stdenv.cc.cc.lib zlib ];
in stdenv.mkDerivation {
  pname = "arrow-shooter";
  inherit version;
  src = if bundle != null then bundle else fetchurl {
    # The same file in each copy; the next one is tried when one does not have this version yet.
    urls = map (owner: "https://github.com/${owner}/arrow-shooter/releases/download/v${version}/ArrowShooter-Linux.tar.gz")
      [ "sona-groop" "jhdrummer3" "carol-weeks" ];
    hash = "sha256-x6dwtViW7Ex0xiO3RrKa8jdat24ou9Y5eTNkw7QqudU=";
  };
  # A folder (the unpacked download) is found by itself; the archive has no top folder.
  sourceRoot = if bundle != null && lib.pathIsDirectory bundle then null else ".";
  nativeBuildInputs = [ makeWrapper ];
  # The game keeps its script at the end of the program file: leave it whole.
  dontStrip = true;
  dontPatchELF = true;
  installPhase = ''
    runHook preInstall
    mkdir -p $out/share/arrow-shooter $out/bin $out/share/applications
    cp -r ArrowShooter sounds fonts README.txt $out/share/arrow-shooter/
    chmod +x $out/share/arrow-shooter/ArrowShooter
    # Plain NixOS has no loader in /lib64, so the program gets the one from Nix. The game's script is at
    # the end of the file, and the last 4 bytes say where it starts: put it at the end again afterwards.
    exe=$out/share/arrow-shooter/ArrowShooter
    start=$(tail -c 4 ArrowShooter | od -An -tu4 | tr -d ' ')
    patchelf --set-interpreter "$(cat $NIX_CC/nix-support/dynamic-linker)" $exe
    at=$(stat -c %s $exe)
    tail -c +$((start + 1)) ArrowShooter | head -c -4 >> $exe
    printf "$(printf '\\x%02x\\x%02x\\x%02x\\x%02x' $((at & 255)) $((at >> 8 & 255)) $((at >> 16 & 255)) $((at >> 24 & 255)))" >> $exe
    makeWrapper $out/share/arrow-shooter/ArrowShooter $out/bin/arrow-shooter \
      --chdir $out/share/arrow-shooter \
      --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath libs}
    install -m644 ${./arrow-shooter.desktop} $out/share/applications/arrow-shooter.desktop
    runHook postInstall
  '';
  meta = {
    description = "Accessible bug-shooting audio game you play by ear";
    homepage = "https://github.com/sona-groop/arrow-shooter";
    license = lib.licenses.agpl3Plus;
    platforms = [ "x86_64-linux" ];
    mainProgram = "arrow-shooter";
  };
}
