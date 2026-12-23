import 'dart:convert';

import 'package:crypto/crypto.dart' show sha256;
import 'package:cryptography/cryptography.dart';
import 'package:cryptography/helpers.dart' show randomBytes;

import '../data/budget_repository.dart' show backupFormat;

/// Marks a backup encrypted with a password. Such a file is a JSON object:
/// a header that says how its key comes from the password, the encrypted
/// backup as `data`, and the `checksum` of all the rest, which tells a
/// damaged file without its password.
const sealedFormat = '$backupFormat-encrypted';

/// The version of the encrypted files written. In 1, the key is the Argon2id
/// of the password with the parameters of the header, and `data` holds, in
/// Base64, the nonce, the text encrypted by XChaCha20-Poly1305 and its tag.
/// The header is authenticated with it.
const sealedVersion = 1;

/// The second choice of parameters RFC 9106 recommends, the one for devices
/// short of memory, which is counted in KiB.
const _kdf = {'memory': 64 * 1024, 'iterations': 3, 'parallelism': 4};

final _cipher = Xchacha20.poly1305Aead();

/// What encrypts the backups, made from a password it does not hold.
class BackupKey {
  const BackupKey(this.bytes, this.kdf);

  factory BackupKey.fromJson(Map<String, Object?> json) => BackupKey(
    base64Decode(json['key']! as String),
    json['kdf']! as Map<String, Object?>,
  );

  final List<int> bytes;

  /// The salt and the parameters that give [bytes] from the password.
  final Map<String, Object?> kdf;

  Map<String, Object?> toJson() => {'key': base64Encode(bytes), 'kdf': kdf};

  static Future<BackupKey> create(String password) =>
      derive(password, {'salt': base64Encode(randomBytes(16)), ..._kdf});

  static Future<BackupKey> derive(
    String password,
    Map<String, Object?> kdf,
  ) async {
    final key =
        await Argon2id(
          memory: kdf['memory']! as int,
          iterations: kdf['iterations']! as int,
          parallelism: kdf['parallelism']! as int,
          hashLength: 32,
        ).deriveKeyFromPassword(
          password: password,
          nonce: base64Decode(kdf['salt']! as String),
        );
    return BackupKey(await key.extractBytes(), kdf);
  }
}

enum BackupProblem { unknown, damaged, newer }

/// Why a file cannot be restored, whatever the password.
class BackupException implements Exception {
  const BackupException(this.problem);

  final BackupProblem problem;
}

List<int> _json(Map<String, Object?> json) => utf8.encode(jsonEncode(json));

/// Encrypts [text], a backup, with [key].
Future<String> sealBackup(String text, BackupKey key) async {
  final header = {
    'format': sealedFormat,
    'version': sealedVersion,
    'kdf': key.kdf,
  };
  final box = await _cipher.encrypt(
    utf8.encode(text),
    secretKey: SecretKey(key.bytes),
    aad: _json(header),
  );
  final file = {...header, 'data': base64Encode(box.concatenation())};
  return jsonEncode({...file, 'checksum': '${sha256.convert(_json(file))}'});
}

/// The backup in [bytes], still encrypted when [isSealed]. Throws a
/// [BackupException] when it cannot be restored.
Map<String, Object?> readBackup(List<int> bytes) {
  final Object? file;
  try {
    file = jsonDecode(utf8.decode(bytes));
  } on FormatException {
    throw BackupException(
      utf8.decode(bytes, allowMalformed: true).contains('"$backupFormat')
          ? BackupProblem.damaged
          : BackupProblem.unknown,
    );
  }
  if (file is! Map<String, Object?>) {
    throw const BackupException(BackupProblem.unknown);
  }
  if (isSealed(file)) {
    if (file['version'] != sealedVersion) {
      throw const BackupException(BackupProblem.newer);
    }
    final summed = {...file}..remove('checksum');
    if (file['checksum'] != '${sha256.convert(_json(summed))}') {
      throw const BackupException(BackupProblem.damaged);
    }
  } else if (file['format'] != backupFormat || file['tables'] is! Map) {
    throw const BackupException(BackupProblem.unknown);
  }
  return file;
}

bool isSealed(Map<String, Object?> file) => file['format'] == sealedFormat;

/// The backup [file] holds encrypted, or null when [password] is not its own.
Future<Map<String, Object?>?> unsealBackup(
  Map<String, Object?> file,
  String password,
) async {
  final key = await BackupKey.derive(
    password,
    file['kdf']! as Map<String, Object?>,
  );
  final header = {...file}
    ..remove('data')
    ..remove('checksum');
  try {
    final text = await _cipher.decrypt(
      SecretBox.fromConcatenation(
        base64Decode(file['data']! as String),
        nonceLength: _cipher.nonceLength,
        macLength: _cipher.macAlgorithm.macLength,
      ),
      secretKey: SecretKey(key.bytes),
      aad: _json(header),
    );
    return readBackup(text);
  } on SecretBoxAuthenticationError {
    return null;
  }
}
