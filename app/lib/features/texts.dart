import 'package:tok_domain/tok_domain.dart';

/// Les bouts de phrase que plusieurs écrans partagent.
String plural(int number, String word) => '$number $word${number > 1 ? 's' : ''}';

String percent(int value) => '$value %';

/// « fa », « do et mi », « do, mi et sol ».
String enumerate(Iterable<String> words) {
  final list = words.toList();
  if (list.length < 2) return list.join();
  return '${list.take(list.length - 1).join(', ')} et ${list.last}';
}

/// Le nom à dire à l'utilisateur, même s'il a choisi de ne pas les écrire sur les touches.
String spokenName(Pitch h, NoteNames names) =>
    h.name(names == NoteNames.none ? NoteNames.french : names);

/// Une minute commencée compte : jouer trente secondes n'est pas « 0 min ».
int minutes(Duration duration) => (duration.inSeconds / 60).ceil();

/// « 45 min », « 2 h 10 ».
String duration(Duration duration) {
  final total = minutes(duration);
  if (total < 60) return '$total min';
  return '${total ~/ 60} h ${(total % 60).toString().padLeft(2, '0')}';
}

/// « 3,5 », « 4 », « 0,33 ».
String decimal(double number) =>
    number.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '').replaceFirst('.', ',');

/// Une phrase reprise au milieu d'une autre.
String tiny(String phrase) => phrase[0].toLowerCase() + phrase.substring(1);
