import 'package:tok_domaine/tok_domaine.dart';

/// Les bouts de phrase que plusieurs écrans partagent.
String pluriel(int nombre, String mot) => '$nombre $mot${nombre > 1 ? 's' : ''}';

String pourcent(int valeur) => '$valeur %';

/// « fa », « do et mi », « do, mi et sol ».
String enumerer(Iterable<String> mots) {
  final liste = mots.toList();
  if (liste.length < 2) return liste.join();
  return '${liste.take(liste.length - 1).join(', ')} et ${liste.last}';
}

/// Le nom à dire à l'utilisateur, même s'il a choisi de ne pas les écrire sur les touches.
String nomParle(Hauteur h, NomDesNotes noms) =>
    h.nom(noms == NomDesNotes.aucun ? NomDesNotes.francais : noms);
