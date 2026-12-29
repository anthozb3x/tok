import 'package:tok_design/tok_design.dart';
import 'package:tok_domaine/tok_domaine.dart' hide Sillon;

/// La pochette d'un morceau : tirée de son nom de dossier, donc toujours la même.
FormePochette pochetteDe(IdMorceau id) {
  // Un calcul écrit ici, et pas `hashCode`, qui peut changer d'une version de Dart à l'autre.
  final somme = id.valeur.codeUnits.fold(6, (h, c) => (h * 31 + c) & 0xFFFFFF);
  return FormePochette.values[somme % FormePochette.values.length];
}
