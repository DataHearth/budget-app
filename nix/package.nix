{
  lib,
  flutter,
  stdenv,
  sqlite,
  copyDesktopItems,
  makeDesktopItem,
}:
let
  appId = "io.github.datahearth.pecule";
  pubspec = lib.splitString "\n" (builtins.readFile ../pubspec.yaml);
in
flutter.buildFlutterApplication {
  pname = "pecule";
  version = lib.removePrefix "version: " (lib.findFirst (lib.hasPrefix "version: ") null pubspec);

  src = lib.fileset.toSource {
    root = ../.;
    fileset = lib.fileset.unions [
      ../assets
      ../l10n.yaml
      ../lib
      ../linux
      ../pubspec.lock
      ../pubspec.yaml
    ];
  };

  autoPubspecLock = ../pubspec.lock;

  # The build hook of sqlite3 downloads a prebuilt library, which the sandbox
  # forbids. The builder nixpkgs has for it also fetches SQLCipher, unused here,
  # and only knows the versions of the package it has a hash for.
  customSourceBuilders.sqlite3 =
    { version, src, ... }:
    stdenv.mkDerivation {
      pname = "sqlite3";
      inherit version src;
      inherit (src) passthru;
      postPatch = ''
        substituteInPlace lib/src/hook/compile/description.dart \
          --replace-fail "return fromGitHub(LibraryType.sqlite3);" \
            "return LookupSystem('${lib.getLib sqlite}/lib/libsqlite3.so');"
      '';
      installPhase = ''
        runHook preInstall
        cp -r . $out
        runHook postInstall
      '';
    };

  nativeBuildInputs = [ copyDesktopItems ];

  # Named after the application id, by which a desktop finds the icon of a
  # window.
  desktopItems = [
    (makeDesktopItem {
      name = appId;
      desktopName = "Pécule";
      genericName = "Envelope budgeting";
      comment = "Envelope budgeting that syncs between your devices";
      exec = "pecule";
      icon = appId;
      categories = [
        "Office"
        "Finance"
      ];
      extraConfig = {
        "GenericName[fr]" = "Budget par enveloppes";
        "Comment[fr]" = "Budget par enveloppes, synchronisé entre vos appareils";
      };
    })
  ];

  postInstall = ''
    install -Dm644 ${./pecule.svg} $out/share/icons/hicolor/scalable/apps/${appId}.svg
  '';

  meta = {
    description = "Envelope budgeting app that syncs between devices without a server";
    homepage = "https://github.com/DataHearth/pecule";
    license = lib.licenses.gpl3Plus;
    mainProgram = "pecule";
    platforms = [
      "x86_64-linux"
      "aarch64-linux"
    ];
  };
}
