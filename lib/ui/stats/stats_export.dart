import 'dart:convert';
import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

/// One table of an export: a title line, a header line, then its rows.
typedef CsvTable = ({
  String title,
  List<String> header,
  List<List<String>> rows,
});

String _field(String value) {
  if (!value.contains(RegExp('[;"\r\n]'))) return value;
  return '"${value.replaceAll('"', '""')}"';
}

/// [tables] one after the other, a blank line between two, as a French
/// spreadsheet opens them: fields separated by semicolons, lines ended by
/// CRLF (RFC 4180), and a byte order mark so that the accents survive.
String csvDocument(List<CsvTable> tables) {
  final out = StringBuffer('\uFEFF');
  for (final (i, t) in tables.indexed) {
    if (i > 0) out.write('\r\n');
    for (final line in [
      [t.title],
      t.header,
      ...t.rows,
    ]) {
      out
        ..write(line.map(_field).join(';'))
        ..write('\r\n');
    }
  }
  return out.toString();
}

/// Writes [content] to [path] in UTF-8, replacing what was there.
Future<void> writeTextFile(String path, String content) =>
    File(path).writeAsBytes(utf8.encode(content), flush: true);

/// Saves a file named [name] holding [content]; returns the name it was
/// saved under, or null when the user cancelled.
typedef FileSaver = Future<String?> Function(String name, String content);

/// Saves [content] as [name]: where the user says in a dialog when the
/// device has one, else in [folder], made if it does not exist yet.
Future<String?> saveText(
  String name,
  String content, {
  required bool dialog,
  required Future<String?> Function(String name) askPath,
  required Future<Directory> Function() folder,
}) async {
  if (dialog) {
    final path = await askPath(name);
    if (path == null) return null;
    await writeTextFile(path, content);
    return path.split(Platform.pathSeparator).last;
  }
  final dir = await folder();
  await dir.create(recursive: true);
  await writeTextFile('${dir.path}${Platform.pathSeparator}$name', content);
  return name;
}

/// The kind of file [name] is, for the save dialog's filter.
XTypeGroup _typeOf(String name) {
  final extension = name.split('.').last.toLowerCase();
  return XTypeGroup(label: extension.toUpperCase(), extensions: [extension]);
}

/// Overridden in tests, which cannot open the system's save dialog.
final fileSaverProvider = Provider<FileSaver>(
  (ref) =>
      (name, content) => saveText(
        name,
        content,
        // file_selector has no save dialog on Android or iOS: there the file
        // goes to the downloads folder path_provider gives the app.
        dialog:
            defaultTargetPlatform == TargetPlatform.linux ||
            defaultTargetPlatform == TargetPlatform.macOS ||
            defaultTargetPlatform == TargetPlatform.windows,
        askPath: (name) async => (await getSaveLocation(
          suggestedName: name,
          acceptedTypeGroups: [_typeOf(name)],
        ))?.path,
        folder: () async =>
            await getDownloadsDirectory() ??
            await getApplicationDocumentsDirectory(),
      ),
);
