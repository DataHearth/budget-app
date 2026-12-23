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
| `flutter run -d linux`                 | Runs the desktop app                            |
| `flutter build apk --debug`            | Local APK, installed with the `.debug` suffix   |

`dart run build_runner` fails here ("version solving failed"): go through
`flutter pub run`.

CI (`.github/workflows/ci.yml`) requires `dart format`, `flutter analyze` and
`flutter test` to pass, then on `main` publishes a signed APK as the `edge`
release, joined by the unsigned Linux, Windows, macOS and iOS builds.

## Architecture

```
lib/core      Month, amounts in cents: pure Dart, no dependency
lib/budget    budget_math.dart: computes one month of budget, a pure function
lib/data      drift databases (budget, device), journal, repository
lib/import    reading bank files (CSV, OFX, QFX, QIF) and sorting their lines
lib/sync      exchange between devices: discovery, encrypted transport, pairing
lib/app       budgets of the device, Riverpod providers, the only link between
              data and UI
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
  depend on the budget, never synced: the list of budgets, the one to open and
  the preferences. Paired devices, bank connections and the date of the last
  backup are in the `meta` table of each budget.
- **`BudgetRepository`** turns user actions into journal batches and exposes
  `watch()`; the UI touches neither the database nor the journal.
- **Amounts are integer cents**, months are `Month` values, dates are
  `YYYY-MM-DD` strings.
- **Every user-facing string lives in `lib/ui/labels.dart`**, in French.
- **Widgets** come from `package:material_ui`, not
  `package:flutter/material.dart`.

## Changing the schema of a budget

1. Edit the tables in `lib/data/database.dart`.
2. Bump `schemaVersion` and add the step to `onUpgrade`.
3. Regenerate `database.g.dart` and commit it with the change: CI does not
   regenerate it.

## Tests

- UI tests go through `testApp` (`test/ui/harness.dart`): in-memory databases,
  demo budget, date pinned to 20 December 2026.
- Use the harness's `settle` and `tapOn`, not `pumpAndSettle`: drift reads
  complete outside the fake clock.

- `testApp` keeps the device off the network. `test/app/devices.dart` runs
  whole app layers, screens left out, that pair and sync over loopback.

## Conventions

- Code, identifiers, comments, documentation and commit messages are in
  English; only the app's user-facing text is in French (`lib/ui/labels.dart`
  and the journal batch labels in `lib/data/budget_repository.dart`).
- Commit messages follow Conventional Commits, one line, no scope:
  `feat: add transaction entry and the account register`. Types in use:
  `feat`, `fix`, `refactor`, `docs`, `build`, `ci`, `chore`.
- The Flutter version is pinned identically in `pubspec.yaml` and by
  `flake.lock`; bump them together, along with the Android SDK versions in
  `flake.nix`.
