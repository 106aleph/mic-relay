{
  description = "Mic Relay - Linux (PipeWire) ↔ Windows (VB-Cable) 双方向マイク中継";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs = { self, nixpkgs }:
    let
      systems = [ "x86_64-linux" "aarch64-linux" ];
      forAll = f: nixpkgs.lib.genAttrs systems (s: f nixpkgs.legacyPackages.${s});
    in
    {
      packages = forAll (pkgs: rec {
        mic-relay = pkgs.callPackage ./nix/package.nix { };
        default = mic-relay;
      });

      apps = forAll (pkgs: rec {
        default = {
          type = "app";
          program = "${self.packages.${pkgs.system}.default}/bin/mic-relay";
        };
      });

      devShells = forAll (pkgs: {
        default = pkgs.mkShell {
          inputsFrom = [ self.packages.${pkgs.system}.default ];
          packages = [ pkgs.go pkgs.gopls pkgs.pipewire ];
          shellHook = ''
            export LD_LIBRARY_PATH="${pkgs.lib.makeLibraryPath (with pkgs; [
              libGL libglvnd libpulseaudio libxkbcommon wayland
              xorg.libX11 xorg.libXcursor xorg.libXrandr xorg.libXinerama xorg.libXi xorg.libXxf86vm
            ])}:$LD_LIBRARY_PATH"
            export MIC_RELAY_FONT=${pkgs.ipafont}/share/fonts/opentype/ipag.otf
          '';
        };
      });

      overlays.default = final: _: { mic-relay = final.callPackage ./nix/package.nix { }; };
      nixosModules.default = import ./nix/module.nix { inherit self; };
    };
}
