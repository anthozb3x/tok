import 'package:tok_design/tok_design.dart';
import 'package:tok_domain/tok_domain.dart' hide Groove;

/// La pochette d'un morceau : tirée de son nom de dossier, donc toujours la même.
SleeveShape sleeveOf(PieceId id) {
  // Un calcul écrit ici, et pas `hashCode`, qui peut changer d'une version de Dart à l'autre.
  final sum = id.value.codeUnits.fold(6, (h, c) => (h * 31 + c) & 0xFFFFFF);
  return SleeveShape.values[sum % SleeveShape.values.length];
}
