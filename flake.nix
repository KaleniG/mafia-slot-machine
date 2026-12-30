{
  description = "Mafia Slot Machine, an Android game, on a PC with keyboard, mouse or gamepad";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";

  outputs = { self, nixpkgs }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
    in
    {
      packages.${system} = rec {
        mafia-slot-machine = pkgs.callPackage ./package.nix { };
        default = mafia-slot-machine;
      };

      overlays.default = final: _prev: {
        mafia-slot-machine = final.callPackage ./package.nix { };
      };

      # programs.mafia-slot-machine.enable = true;
      nixosModules.default = import ./nix/module.nix [ "environment" "systemPackages" ];
      homeManagerModules.default = import ./nix/module.nix [ "home" "packages" ];

      checks.${system} = {
        build = self.packages.${system}.default;
        shellcheck = pkgs.runCommand "shellcheck" { } ''
          ${pkgs.shellcheck}/bin/shellcheck ${./mafia-slot-machine} ${./make-zip} ${./android/build.sh}
          touch $out
        '';
      };
    };
}
