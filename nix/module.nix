# The same module for NixOS and Home Manager; they only differ in where packages go.
packagesPath:
{ config, lib, pkgs, ... }:

let
  cfg = config.programs.mafia-slot-machine;
in
{
  options.programs.mafia-slot-machine = {
    enable = lib.mkEnableOption "Mafia Slot Machine, an Android game, in a small Android machine. The game itself is installed afterwards, with `mafia-slot-machine install`";

    gameFolder = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      example = "$HOME/Games/MafiaSlotMachine";
      description = "The folder the game and its progress are kept in. null means ~/.local/share/mafia-slot-machine.";
    };

    package = lib.mkOption {
      type = lib.types.package;
      default = pkgs.callPackage ../package.nix { inherit (cfg) gameFolder; };
      defaultText = lib.literalExpression "pkgs.callPackage ./package.nix { inherit (config.programs.mafia-slot-machine) gameFolder; }";
      description = "The package with the launcher, the app menu entry and the icon.";
    };
  };

  config = lib.mkIf cfg.enable (lib.setAttrByPath packagesPath [ cfg.package ]);
}
