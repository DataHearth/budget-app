# Pécule

Envelope budgeting app, in Flutter: every euro in the accounts is assigned to a
category, month by month. It speaks French and English.

## Development

The environment is provided by a Nix flake (flake-parts + numtide/devshell),
loaded automatically by direnv. It brings Flutter, JDK 21 and the Android SDK.

```sh
direnv allow        # or: nix develop
flutter pub get
flutter run -d linux
```

In debug mode, a device without a budget starts on one filled with demo data.

| Command                              | Purpose                               |
| ------------------------------------ | ------------------------------------- |
| `flutter analyze`                    | Static analysis                       |
| `flutter test`                       | Tests                                 |
| `nix fmt`                            | Formatting (Nix and Dart, via treefmt) |
| `flutter pub run build_runner build` | Regenerates the drift code            |
| `flutter gen-l10n`                   | Regenerates the texts of the app      |
| `flutter build apk --debug`          | Local Android APK                     |
| `nix build`                          | Linux app, as a Nix package           |

## Code layout

| Folder       | Contents                                              |
| ------------ | ----------------------------------------------------- |
| `lib/core`   | Months and amounts                                    |
| `lib/budget` | Computation of one month of budget                    |
| `lib/data`   | SQLite databases (drift), operation journal, repository |
| `lib/import` | Reading bank files (CSV, OFX, QFX, QIF)               |
| `lib/sync`   | Discovery, pairing and exchange between devices       |
| `lib/app`    | Budgets of the device, Riverpod providers             |
| `lib/l10n`   | Texts of the app, in French and English               |
| `lib/theme`  | Theme                                                 |
| `lib/ui`     | Screens                                               |

Data is stored as a journal of operations, of which the other tables are
projections: this is what makes undo and syncing between devices possible.

Each budget has a database of its own, `pecule.sqlite` for the first one and
`pecule-<uuid>.sqlite` for the others, next to `device.sqlite`, which holds the
list of budgets and the preferences of the device. One budget is open at a
time.

`lib/data/database.g.dart` and `lib/data/device_database.g.dart` are generated
by drift and committed: after changing the file next to them, regenerate them
and include them in the commit. The same goes for the Dart files of `lib/l10n`,
which `flutter gen-l10n` generates from `app_fr.arb` and `app_en.arb`.

## Syncing devices

Paired devices exchange their changes directly, encrypted, while the app is
open on the same local network. There is no server and no account. Pairing
concerns one budget, which has to be open on both devices.

| Port      | Purpose                                                          |
| --------- | ---------------------------------------------------------------- |
| TCP 47800 | Pairing and exchanges; any free port when it is already taken    |
| UDP 5353  | Finding the other devices (multicast DNS)                        |

A firewall has to let both in. With TCP 47800 closed on one device, syncing
still works when that device calls the other, but none can join it. With UDP
5353 closed, joining takes the QR code, or the address and the code shown under
it.

## NixOS

The flake provides the Linux app, which `nix run github:DataHearth/pecule`
starts, and a NixOS module that also opens its ports:

```nix
{
  inputs.pecule.url = "github:DataHearth/pecule";

  # In the modules of the machine:
  imports = [ inputs.pecule.nixosModules.default ];
  programs.pecule = {
    enable = true;
    openFirewall = true;
  };
}
```

With Home Manager alone, add `inputs.pecule.packages.${system}.default` to
`home.packages`.

## Android

A local build does not have the release key: it is signed with the debug key
and installs as `io.github.datahearth.pecule.debug`, next to the published
version.

The published APK updates itself: once a day, unless the settings say not to,
the app reads `pecule-edge.json` in the `edge` release, and offers to download
and install the APK next to it when its build number is higher. The request
holds nothing about the user nor the device. This only concerns an APK
installed by hand: when a store or a package manager had a part in the
installation, or when Android does not tell, no request is made and the
settings show nothing of it.

## Continuous integration

Every push and pull request runs formatting, analysis and tests. On `main`, CI
then builds a signed APK and publishes it to the `edge` release, replaced on
each build, next to `pecule-edge.json`, which gives its build number, version,
SHA-256 and size. Signing needs the `KEYSTORE_BASE64` and `KEYSTORE_PASSWORD`
secrets. The Linux, Windows, macOS and iOS builds join the release once they
are ready. None of them is signed: Windows and macOS warn before the first
launch, and the iOS one has to be signed with an Apple account before an
iPhone installs it.

## License

[GPL-3.0-or-later](LICENSE)
