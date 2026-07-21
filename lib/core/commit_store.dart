import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import 'commit.dart';
import 'uuid7.dart';

/// Reads and writes commit metadata under `commits/<commitId>.json` inside
/// a `.mms` package. Commit files are never rewritten or deleted — even
/// backup pruning only ever discards the (potentially large) object
/// content, not this metadata, to keep the commit graph connected.
class CommitStore {
  final Directory commitsDirectory;

  CommitStore(Directory packagePath)
    : commitsDirectory = Directory(p.join(packagePath.path, 'commits'));

  Future<void> save(Commit commit) async {
    await commitsDirectory.create(recursive: true);
    final file = File(p.join(commitsDirectory.path, '${commit.commitId}.json'));
    await file.writeAsString(jsonEncode(commit.toJson()));
  }

  Future<Commit> load(UUID7 commitId) async {
    final file = File(p.join(commitsDirectory.path, '$commitId.json'));
    return Commit.fromJson(
      jsonDecode(await file.readAsString()) as Map<String, dynamic>,
    );
  }

  Future<List<Commit>> loadAll() async {
    if (!await commitsDirectory.exists()) {
      return [];
    }

    final entries = await commitsDirectory
        .list()
        .where((entry) => entry is File && entry.path.endsWith('.json'))
        .toList();

    return Future.wait(
      entries.map((entry) async {
        final contents = await File(entry.path).readAsString();
        return Commit.fromJson(jsonDecode(contents) as Map<String, dynamic>);
      }),
    );
  }
}
