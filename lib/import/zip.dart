import 'dart:convert';
import 'dart:io' show ZLibDecoder;
import 'dart:typed_data';

/// One file of a ZIP archive, uncompressed.
typedef ZipEntry = ({String name, Uint8List bytes});

/// Whether [bytes] start like a ZIP archive.
bool isZip(Uint8List bytes) =>
    bytes.length >= 4 &&
    bytes[0] == 0x50 &&
    bytes[1] == 0x4B &&
    bytes[2] == 0x03 &&
    bytes[3] == 0x04;

/// The files of the ZIP archive [bytes], stored or deflated, folders left
/// out. Throws a [FormatException] when it is not an archive this can read.
///
/// Sizes and offsets are taken from the central directory at the end of the
/// archive: the local headers leave them at zero when the archive was written
/// as a stream.
List<ZipEntry> readZip(Uint8List bytes) {
  try {
    return _entries(bytes);
  } on RangeError {
    throw const FormatException('damaged ZIP archive');
  }
}

List<ZipEntry> _entries(Uint8List bytes) {
  final data = ByteData.sublistView(bytes);
  int u16(int at) => data.getUint16(at, Endian.little);
  int u32(int at) => data.getUint32(at, Endian.little);

  // The end record is 22 bytes, followed by a comment of up to 64 KiB.
  var end = -1;
  for (
    var i = bytes.length - 22;
    i >= 0 && i >= bytes.length - 22 - 0xFFFF;
    i--
  ) {
    if (u32(i) == 0x06054B50) {
      end = i;
      break;
    }
  }
  if (end < 0) throw const FormatException('not a ZIP archive');
  final count = u16(end + 10);
  var at = u32(end + 16);

  final entries = <ZipEntry>[];
  for (var n = 0; n < count; n++) {
    if (at + 46 > bytes.length || u32(at) != 0x02014B50) {
      throw const FormatException('damaged ZIP directory');
    }
    final flags = u16(at + 8);
    final method = u16(at + 10);
    final packed = u32(at + 20);
    final size = u32(at + 24);
    final nameLength = u16(at + 28);
    final extraLength = u16(at + 30);
    final commentLength = u16(at + 32);
    final local = u32(at + 42);
    final nameBytes = bytes.sublist(at + 46, at + 46 + nameLength);
    // Bit 11 says the name is UTF-8. Without it the name is CP437, read here
    // as Latin-1: both agree on the ASCII names exports use.
    final name = flags & 0x800 != 0
        ? utf8.decode(nameBytes, allowMalformed: true)
        : latin1.decode(nameBytes);
    at += 46 + nameLength + extraLength + commentLength;
    if (name.endsWith('/')) continue;
    if (flags & 0x1 != 0) throw const FormatException('encrypted ZIP entry');

    if (local + 30 > bytes.length || u32(local) != 0x04034B50) {
      throw const FormatException('damaged ZIP entry');
    }
    final start = local + 30 + u16(local + 26) + u16(local + 28);
    if (start + packed > bytes.length) {
      throw const FormatException('truncated ZIP entry');
    }
    final raw = Uint8List.sublistView(bytes, start, start + packed);
    final Uint8List content = switch (method) {
      0 => Uint8List.fromList(raw),
      8 => Uint8List.fromList(ZLibDecoder(raw: true).convert(raw)),
      _ => throw FormatException('unsupported ZIP compression $method'),
    };
    if (content.length != size) {
      throw const FormatException('ZIP entry of the wrong size');
    }
    entries.add((name: name, bytes: content));
  }
  return entries;
}
