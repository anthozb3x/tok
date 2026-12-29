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

/// Une minute commencée compte : jouer trente secondes n'est pas « 0 min ».
int minutes(Duration duree) => (duree.inSeconds / 60).ceil();

/// « 45 min », « 2 h 10 ».
String duree(Duration duree) {
  final total = minutes(duree);
  if (total < 60) return '$total min';
  return '${total ~/ 60} h ${(total % 60).toString().padLeft(2, '0')}';
}

/// « 3,5 », « 4 », « 0,33 ».
String decimal(double nombre) =>
    nombre.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '').replaceFirst('.', ',');

/// Une phrase reprise au milieu d'une autre.
String minuscule(String phrase) => phrase[0].toLowerCase() + phrase.substring(1);
