{ lib
, stdenv
, fetchurl
, makeWrapper
, makeDesktopItem
, copyDesktopItems
, qemu_kvm
, libarchive
, cpio
, coreutils
, diffutils
, e2fsprogs
, findutils
, gnugrep
, gnused
, libnotify
, util-linux
, zenity
  # Where the game and its progress are kept, e.g. "$HOME/Games/MafiaSlotMachine".
  # null: ~/.local/share/mafia-slot-machine
, gameFolder ? null
}:

let
  # A free Android for PCs. Version 7.1, the newest one there is for 32-bit
  # processors: the game has no 64-bit code.
  android = fetchurl {
    url = "https://downloads.sourceforge.net/project/android-x86/Release%207.1/android-x86-7.1-r5-k419.iso";
    name = "android-x86-7.1-r5-k419.iso";
    hash = "sha256-zBGDpWYUa1c69LbMSmbIcOngrssYuqAYNFYBNFC2Htg=";
  };

  wrapperArgs = [
    "--set" "MAFIASLOTMACHINE_PACKAGED" "1"
    "--prefix" "PATH" ":" (lib.makeBinPath [ qemu_kvm coreutils diffutils e2fsprogs findutils gnugrep gnused libnotify util-linux zenity ])
  ] ++ lib.optionals (gameFolder != null) [
    # Double quotes, so that $HOME in it works.
    "--run" ''export MAFIASLOTMACHINE_DIR="''${MAFIASLOTMACHINE_DIR:-${gameFolder}}"''
  ];
in
stdenv.mkDerivation {
  pname = "mafia-slot-machine";
  version = "1.0.0";

  src = lib.fileset.toSource {
    root = ./.;
    fileset = lib.fileset.unions [ ./mafia-slot-machine ./icon.png ./android ];
  };

  nativeBuildInputs = [ makeWrapper copyDesktopItems libarchive cpio ];
  # Nix would note the folder of this package in the library for Android. Then the prepared start,
  # which only fits exactly this Android, would be lost with every new icon.
  env.NIX_NO_SELF_RPATH = true;
  hardeningDisable = [ "all" ]; # controls.c has no C library to go with it
  dontConfigure = true;

  desktopItems = [
    (makeDesktopItem {
      name = "mafia-slot-machine";
      desktopName = "Mafia Slot Machine";
      comment = "A slot machine with gangsters";
      exec = "mafia-slot-machine choose";
      icon = "mafia-slot-machine";
      categories = [ "Game" ];
      startupWMClass = "qemu";
      actions.full = { name = "Play in Full Screen"; exec = "mafia-slot-machine play"; };
      actions.window = { name = "Play in a Small Window"; exec = "mafia-slot-machine window"; };
    })
  ];

  buildPhase = ''
    runHook preBuild
    mkdir system
    bsdtar -xf ${android} -C system kernel initrd.img
    chmod u+w system/*
    mv system/initrd.img system/initrd-android.img
    CC=$CC TIME=1 bash android/build.sh system
    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall
    install -Dm755 mafia-slot-machine $out/bin/mafia-slot-machine
    install -Dm644 icon.png $out/share/icons/hicolor/256x256/apps/mafia-slot-machine.png
    system=$out/share/mafia-slot-machine
    install -Dm644 -t $system system/kernel system/initrd.img
    install -Dm755 -t $system system/gamepad system/window.so
    ln -s ${android} $system/android.iso
    runHook postInstall
  '';

  postFixup = ''
    wrapProgram $out/bin/mafia-slot-machine --set MAFIASLOTMACHINE_SYSTEM $out/share/mafia-slot-machine ${lib.escapeShellArgs wrapperArgs}
  '';

  meta = {
    description = "Plays the Android game Mafia Slot Machine on a PC, with keyboard, mouse or gamepad; the game itself is not included";
    homepage = "https://github.com/KaleniG/mafia-slot-machine";
    license = lib.licenses.mit;
    mainProgram = "mafia-slot-machine";
    platforms = [ "x86_64-linux" ];
  };
}
