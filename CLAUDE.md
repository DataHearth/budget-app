# Pécule

Envelope budgeting app, in Flutter. The Dart package is `pecule` and the
application id `io.github.datahearth.pecule`.

## Commands

The environment comes from the flake (loaded by direnv): Flutter, JDK 21, the
Android SDK, treefmt.

| Command                                | Purpose                                         |
| -------------------------------------- | ----------------------------------------------- |
| `flutter pub get`                      | Dependencies                                    |
| `flutter analyze`                      | Static analysis                                 |
| `flutter test`                         | All tests                                       |
| `flutter test test/ui/setup_test.dart` | A single file                                   |
| `nix fmt`                              | Formats Nix and Dart                            |
| `flutter pub run build_runner build`   | Regenerates `lib/data/*.g.dart` (drift)         |
| `flutter gen-l10n`                     | Regenerates `lib/l10n/app_*.dart` (gen_l10n)    |
| `flutter run -d linux`                 | Runs the desktop app                            |
| `flutter build apk --debug`            | Local APK, installed with the `.debug` suffix   |
| `nix build`                            | Linux app, as a Nix package (`nix/`)            |

`dart run build_runner` fails here ("version solving failed"): go through
`flutter pub run`.

CI (`.github/workflows/ci.yml`) requires `dart format`, `flutter analyze` and
`flutter test` to pass, then on `main` publishes a signed APK as the `edge`
release, with `pecule-edge.json` that describes it, joined by the unsigned
Linux, Windows, macOS and iOS builds.

## Architecture

```
lib/core      Month, amounts in cents: pure Dart, no dependency
lib/budget    budget_math.dart: computes one month of budget, a pure function
lib/data      drift databases (budget, device), journal, repository
lib/import    reading bank files (CSV, OFX, QFX, QIF) and sorting their lines
lib/sync      exchange between devices: discovery, encrypted transport, pairing
lib/app       budgets of the device, Riverpod providers, the only link between
              data and UI
lib/l10n      texts of the app, French and English, and the `l10n` that reads them
lib/theme     colors, metrics and theme
lib/ui        screens, one folder per area
```

- **The journal is the source of truth.** Every write to synced data goes
  through `Journal.commit` (`lib/data/journal.dart`), which appends the
  operations to the `ops` table and updates the projection table in the same
  transaction. Never write to a projection table directly: undo and the merge
  between devices are rebuilt from `ops`.
- **Projection tables are written one field at a time**, starting from a row
  that only has its id: every new column must be nullable or have a default.
- **Devices sync with no server**, by exchanging the operations each one
  lacks over the local network. `lib/sync` knows nothing of the budget: it goes
  through `SyncStore`, implemented by `lib/data/budget_sync_store.dart`.
  `lib/app/device_sync.dart` decides when to sync and holds the one state the
  UI watches. What the app writes on its own (scheduled occurrences, bank
  lines) waits for `DeviceSync.catchUp`, or it would win over edits made
  elsewhere. Only `DeviceSync.erase` may erase the budget.
- **Two devices only sync on the same `schemaVersion`**, and never change the
  wire format without changing its version: other devices may run an older app.
- **One database per budget, one budget open at a time.** `Budgets`
  (`lib/app/budgets.dart`) opens it in a `ProviderContainer` of its own and
  drops both on a switch: no global or static state may hold anything of a
  budget. The first budget is `pecule.sqlite`, the others
  `pecule-<uuid>.sqlite`.
- **`device.sqlite`** (`lib/data/device_database.dart`) holds what does not
  depend on the budget, never synced: the list of budgets, the one to open,
  the preferences, the Enable Banking application, and the consents of the banks
  whose budget was deleted, which another budget can take up. Paired devices,
  the log of the bank syncs and the date of the last backup are in the `meta`
  table of each budget; its bank connections are synced with it.
- **The Android app updates itself** (`lib/app/updates.dart`, `AppUpdates.kt`)
  only when a person installed the published APK: with a store or a package
  manager, or when in doubt, nothing of it shows and no request is made. Installed apps read `pecule-edge.json`: a change
  to its fields or to the address of the release cuts the older ones off from
  every update.
- **`docs/` is the site GitHub Pages publishes.** `docs/bank/` hands the answer
  of a bank to the app waiting on the device (`lib/app/bank_return.dart`): users
  declare its address to Enable Banking, so neither the address nor the port it
  leads to may change.
- **`BudgetRepository`** turns user actions into journal batches and exposes
  `watch()`; the UI touches neither the database nor the journal.
- **Amounts are integer cents**, months are `Month` values, dates are
  `YYYY-MM-DD` strings.
- **Every user-facing string lives in `lib/l10n/app_fr.arb` and
  `app_en.arb`**, and is read with `l10n.someKey` (`lib/l10n/l10n.dart`), which
  needs no `BuildContext`. `lib/ui/labels.dart` only holds what chooses between
  texts or puts several together. Neither text nor date goes in a `static` or
  top-level `final`: it would keep the language it was first read in.
- **The language belongs to the device**, not to a budget: French when the
  system speaks French, English otherwise, unless the settings say so.
  `LanguageScope` (`lib/ui/language.dart`) sets `l10n` and redraws the whole
  tree. Amounts and the first day of the week follow the budget, not the
  language.
- **Names the app stores stay in French in the database**, whatever the
  language, so that devices in two languages share them: account types, the
  payees of opening balances, adjustments and transfers, the group of card
  payments. Compare the stored name, show it through
  `lib/budget/stored_names.dart`, and pass what an edited field holds through
  `storedPayee` before saving it.
- **Widgets** come from `package:material_ui`, not
  `package:flutter/material.dart`.

## Changing the schema of a budget

1. Edit the tables in `lib/data/database.dart`.
2. Bump `schemaVersion` and add the step to `onUpgrade`.
3. Regenerate `database.g.dart` and commit it with the change: CI does not
   regenerate it.

## Adding or changing a text

1. Edit `lib/l10n/app_fr.arb`, the template, and `app_en.arb`. Keys are
   camelCase, prefixed by area (`budgetAddCategory`), or by `common` when
   several areas share them. Placeholders are typed, plurals and choices use the
   ICU syntax, and a `description` is only for what a translator could not
   guess.
2. Run `flutter gen-l10n`, as `flutter pub get` and every build also do, and
   commit the generated Dart with the change.

The texts iOS and macOS show when asking for a permission are in
`{ios,macos}/Runner/{fr,en}.lproj/InfoPlist.strings`.

## Tests

- UI tests go through `testApp` (`test/ui/harness.dart`): in-memory databases,
  demo budget, date pinned to 20 December 2026.
- `testApp` runs in French unless given a `locale`.
  `test/ui/english_test.dart` goes through the screens in English and fails on a
  text cut or left in French: add new screens to its lists.
- Use the harness's `settle` and `tapOn`, not `pumpAndSettle`: drift reads
  complete outside the fake clock.

- `testApp` keeps the device off the network. `test/app/devices.dart` runs
  whole app layers, screens left out, that pair and sync over loopback.

## Conventions

- Code, identifiers, comments, documentation and commit messages are in
  English; only the app's user-facing text is also in French
  (`lib/l10n/app_fr.arb`).
- Commit messages follow Conventional Commits, one line, no scope:
  `feat: add transaction entry and the account register`. Types in use:
  `feat`, `fix`, `refactor`, `docs`, `build`, `ci`, `chore`.
- The Flutter version is pinned identically in `pubspec.yaml` and by
  `flake.lock`; bump them together, along with the Android SDK versions in
  `flake.nix`.
