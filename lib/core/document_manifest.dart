import 'uuid7.dart';

/// The near-immutable `document.json` inside a `.mms` package.
///
/// Only stores what never (or almost never) changes: identity, creation
/// date, original extension and format version. Everything else (current
/// commit, heads, conflicts) is computed from the commit graph instead.
class DocumentManifest {
  final UUID7 documentId;
  final DateTime createdAt;
  final String originalExtension;
  final int formatVersion;

  const DocumentManifest({
    required this.documentId,
    required this.createdAt,
    required this.originalExtension,
    required this.formatVersion,
  });

  factory DocumentManifest.fromJson(Map<String, dynamic> json) {
    return DocumentManifest(
      documentId: UUID7(json['documentId'] as String),
      createdAt: DateTime.parse(json['createdAt'] as String),
      originalExtension: json['originalExtension'] as String,
      formatVersion: json['formatVersion'] as int,
    );
  }

  Map<String, dynamic> toJson() => {
    'documentId': documentId.toString(),
    'createdAt': createdAt.toIso8601String(),
    'originalExtension': originalExtension,
    'formatVersion': formatVersion,
  };
}
