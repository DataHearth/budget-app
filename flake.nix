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
    inputs@{ self, flake-parts, ... }:
    flake-parts.lib.mkFlake { inherit inputs; } {
      imports = [
        inputs.devshell.flakeModule
        inputs.treefmt-nix.flakeModule
      ];

      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];

      flake.nixosModules = rec {
        pecule = import ./nix/module.nix self;
        default = pecule;
      };

      perSystem =
        {
          config,
          pkgs,
          system,
          ...
        }:
        let
          flutter = pkgs.flutter;
          jdk = pkgs.jdk21;
          # Gradle cannot install a missing component into the read-only
          # store, so every version a build asks for has to be listed: those
          # of this Flutter (FlutterExtension.kt in its Gradle plugin), and
          # platform 35 and CMake 3.22.1, which the jni plugin builds with.
          buildToolsVersion = "36.0.0";
          android = pkgs.androidenv.composeAndroidPackages {
            platformVersions = [
              "35"
              "36"
            ];
            buildToolsVersions = [ buildToolsVersion ];
            includeNDK = true;
            ndkVersions = [ "28.2.13676358" ];
            includeCmake = true;
            cmakeVersions = [ "3.22.1" ];
          };
          androidHome = "${android.androidsdk}/libexec/android-sdk";
        in
        {
          # The Android SDK is unfree and only builds once its licence is
          # accepted.
          _module.args.pkgs = import inputs.nixpkgs {
            inherit system;
            config = {
              allowUnfree = true;
              android_sdk.accept_license = true;
            };
          };

          packages = rec {
            pecule = pkgs.callPackage ./nix/package.nix { };
            default = pecule;
          };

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
              {
                name = "JAVA_HOME";
                value = jdk.home;
              }
              {
                name = "ANDROID_HOME";
                value = androidHome;
              }
              # The aapt2 Gradle downloads from Maven is a generic Linux
              # binary that does not run on NixOS without nix-ld.
              {
                name = "GRADLE_OPTS";
                value = "-Dorg.gradle.project.android.aapt2FromMavenOverride=${androidHome}/build-tools/${buildToolsVersion}/aapt2";
              }
            ];
            packages = [
              flutter
              jdk
              pkgs.nixfmt
              config.treefmt.build.wrapper
            ];
          };
        };
    };
}
