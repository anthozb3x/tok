import 'package:tok_design/tok_design.dart';
import 'package:tok_domain/tok_domain.dart' hide Groove;

/// The sleeve of a piece: drawn from its folder name, so always the same.
SleeveShape sleeveOf(PieceId id) {
  // A computation written here rather than `hashCode`, which may change between Dart versions.
  final sum = id.value.codeUnits.fold(6, (h, c) => (h * 31 + c) & 0xFFFFFF);
  return SleeveShape.values[sum % SleeveShape.values.length];
}
