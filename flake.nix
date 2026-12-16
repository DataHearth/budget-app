{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    flake-parts.url = "github:hercules-ci/flake-parts";
    devshell.url = "github:numtide/devshell";
    treefmt-nix = {
      url = "github:numtide/treefmt-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    inputs@{ flake-parts, ... }:
    flake-parts.lib.mkFlake { inherit inputs; } {
      imports = [
        inputs.devshell.flakeModule
        inputs.treefmt-nix.flakeModule
      ];

      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      perSystem =
        { config, pkgs, ... }:
        let
          flutter = pkgs.flutter;
        in
        {
          # `nix fmt` and `treefmt` in the devshell.
          treefmt = {
            projectRootFile = "flake.nix";
            programs.nixfmt.enable = true;
            # The dart that ships with the devshell's Flutter, so `nix fmt`
            # and `dart format` in the shell can never disagree.
            settings.formatter.dart = {
              command = "${flutter}/bin/dart";
              options = [ "format" ];
              includes = [ "*.dart" ];
            };
          };

          devshells.default = {
            env = [
              # `flutter run -d chrome` and `flutter test --platform chrome`.
              {
                name = "CHROME_EXECUTABLE";
                value = "${pkgs.chromium}/bin/chromium";
              }
            ];
            packages = [
              flutter
              pkgs.nixfmt
              config.treefmt.build.wrapper
            ];
          };
        };
    };
}
