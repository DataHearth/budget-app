import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/sealed_backup.dart';
import '../../import/statement.dart';
import '../../import/ynab.dart';
import '../../l10n/l10n.dart';
import '../import/import_screen.dart' show PickedStatement;

/// What a budget can start from, told from the files themselves.
sealed class StartFile {
  const StartFile();
}

class StartFromBackup extends StartFile {
  const StartFromBackup(this.file);

  final PickedStatement file;
}

/// Several files when the export was unpacked.
class StartFromYnab extends StartFile {
  const StartFromYnab(this.files);

  final List<PickedStatement> files;
}

class StartFromStatement extends StartFile {
  const StartFromStatement(this.file);

  final PickedStatement file;
}

/// A backup that cannot be read, or null when the files are nothing known.
class StartFromNothing extends StartFile {
  const StartFromNothing([this.backup]);

  final BackupProblem? backup;
}

StartFile recognize(List<PickedStatement> files) {
  final file = files.first;
  if (files.length == 1) {
    try {
      readBackup(file.bytes);
      return StartFromBackup(file);
    } on BackupException catch (e) {
      if (e.problem != BackupProblem.unknown) {
        return StartFromNothing(e.problem);
      }
    }
  }
  // Before the statements: the files of an unpacked export are CSV too.
  try {
    readYnabExport([for (final f in files) (name: f.name, bytes: f.bytes)]);
    return StartFromYnab(files);
  } on YnabFileException catch (e) {
    // Half an export: the takeover says what is missing.
    if (e.problem case YnabFileProblem.noRegister || YnabFileProblem.noPlan) {
      return StartFromYnab(files);
    }
  }
  return files.length == 1 && formatOfFile(file.name) != null
      ? StartFromStatement(file)
      : const StartFromNothing();
}

Future<List<PickedStatement>> _pick() async {
  final desktop =
      defaultTargetPlatform == TargetPlatform.linux ||
      defaultTargetPlatform == TargetPlatform.macOS ||
      defaultTargetPlatform == TargetPlatform.windows;
  final files = await openFiles(
    acceptedTypeGroups: [
      // Phones filter by MIME type, and most of these files have none.
      if (desktop)
        XTypeGroup(
          label: l10n.onboardingFileTypes,
          extensions: [
            'json',
            'zip',
            'tsv',
            for (final f in StatementFormat.values) f.name,
          ],
        ),
    ],
  );
  return [for (final f in files) (name: f.name, bytes: await f.readAsBytes())];
}

/// Overridden in tests, which cannot open the system's file dialog.
final startFilePickerProvider =
    Provider<Future<List<PickedStatement>> Function()>((ref) => _pick);
