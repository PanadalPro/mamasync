import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import 'backup_policy.dart';

/// Reads and writes `backups.json`, the per-document retention policy.
/// Missing the file at all means "use the defaults".
class BackupPolicyStore {
  final File file;

  BackupPolicyStore(Directory packagePath)
    : file = File(p.join(packagePath.path, 'backups.json'));

  Future<BackupPolicy> load() async {
    if (!await file.exists()) {
      return BackupPolicy.defaults();
    }

    final contents = await file.readAsString();
    return BackupPolicy.fromJson(jsonDecode(contents) as Map<String, dynamic>);
  }

  Future<void> save(BackupPolicy policy) async {
    await file.writeAsString(jsonEncode(policy.toJson()));
  }
}
