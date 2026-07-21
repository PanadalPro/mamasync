import 'package:uuid/uuid.dart';

/// A time-ordered UUID (v7). Lexicographic order on [value] matches creation
/// order, which lets [CommitGraph] sort commits without parsing timestamps.
class UUID7 implements Comparable<UUID7> {
  final String value;

  static final _uuidRegex = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-7[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
    caseSensitive: false,
  );

  UUID7(this.value) {
    if (!_uuidRegex.hasMatch(value)) {
      throw FormatException('Invalid UUID v7: $value');
    }
  }

  UUID7.generate() : value = const Uuid().v7();

  DateTime get createdAt {
    final hex = value.replaceAll('-', '').substring(0, 12);
    final ms = int.parse(hex, radix: 16);
    return DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true);
  }

  @override
  String toString() => value;

  @override
  bool operator ==(Object other) => other is UUID7 && other.value == value;

  @override
  int get hashCode => value.hashCode;

  @override
  int compareTo(UUID7 other) => value.compareTo(other.value);
}
