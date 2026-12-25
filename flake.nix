{
  description = "Arpeggio: a leader key for Hyprland. Tap a key, type a few letters, run anything.";
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs = { self, nixpkgs }:
    let
      systems = [ "x86_64-linux" "aarch64-linux" ];
      each = f: nixpkgs.lib.genAttrs systems (s: f nixpkgs.legacyPackages.${s});
    in
    {
      # $out/share/arpeggio = the folder `require("arpeggio")` loads
      packages = each (pkgs: {
        default = pkgs.stdenvNoCC.mkDerivation {
          pname = "arpeggio";
          version = "1.0.0";
          src = self;
          dontBuild = true;
          installPhase = ''
            mkdir -p $out/share/arpeggio $out/bin
            cp -r init.lua apgo.lua tree.lua shell bin examples extras $out/share/arpeggio/
            for x in stats app; do ln -s ../share/arpeggio/bin/arpeggio-$x $out/bin/arpeggio-$x; done
          '';
          meta = { description = "Leader key menus for Hyprland"; license = pkgs.lib.licenses.mit; platforms = pkgs.lib.platforms.linux; };
        };
      });

      # Home Manager: programs.arpeggio.enable = true → ~/.config/hypr/arpeggio + Quickshell
      homeModules.default = { config, lib, pkgs, ... }: {
        options.programs.arpeggio.enable = lib.mkEnableOption "Arpeggio, leader key menus for Hyprland";
        config = lib.mkIf config.programs.arpeggio.enable {
          home.packages = [ pkgs.quickshell self.packages.${pkgs.stdenv.hostPlatform.system}.default ];
          xdg.configFile."hypr/arpeggio".source = "${self.packages.${pkgs.stdenv.hostPlatform.system}.default}/share/arpeggio";
        };
      };

      # NixOS: tapping Super alone opens the menu (keyd)
      nixosModules.tap-super = import ./extras/keyd.nix;

      checks = each (pkgs: {
        engine = pkgs.runCommand "arpeggio-engine-test" { nativeBuildInputs = [ pkgs.lua5_5 ]; } ''
          lua ${self}/tests/engine_test.lua ${self} && touch $out
        '';
        ink = pkgs.runCommand "arpeggio-ink-test" { nativeBuildInputs = [ pkgs.quickjs ]; } ''
          (sed 1d ${self}/shell/ink.js; cat ${self}/tests/ink_test.js) > t.js; qjs t.js && touch $out
        '';
        # the README's hyprland.lua, parsed by the real Hyprland
        config = pkgs.runCommand "arpeggio-verify-config" { nativeBuildInputs = [ pkgs.hyprland ]; } ''
          export HOME=$PWD XDG_RUNTIME_DIR=$PWD; mkdir -p .config/hypr
          ln -s ${self} .config/hypr/arpeggio
          echo 'require("arpeggio").setup({ leader = { "SUPER + space", "XF86Tools" }, terminal = "foot" })' > .config/hypr/hyprland.lua
          Hyprland --verify-config | tee log; grep -q "config ok" log && touch $out
        '';
      });
    };
}
