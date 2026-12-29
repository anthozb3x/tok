import 'package:tok_domain/tok_domain.dart';

/// The bits of sentences several screens share.
String plural(int number, String word) => '$number $word${number > 1 ? 's' : ''}';

String percent(int value) => '$value %';

/// "fa", "do et mi", "do, mi et sol".
String enumerate(Iterable<String> words) {
  final list = words.toList();
  if (list.length < 2) return list.join();
  return '${list.take(list.length - 1).join(', ')} et ${list.last}';
}

/// The name to tell the user, even if they chose not to write names on the keys.
String spokenName(Pitch h, NoteNames names) =>
    h.name(names == NoteNames.none ? NoteNames.french : names);

/// A started minute counts: playing thirty seconds is not "0 min".
int minutes(Duration duration) => (duration.inSeconds / 60).ceil();

/// "45 min", "2 h 10".
String duration(Duration duration) {
  final total = minutes(duration);
  if (total < 60) return '$total min';
  return '${total ~/ 60} h ${(total % 60).toString().padLeft(2, '0')}';
}

/// "3,5", "4", "0,33".
String decimal(double number) =>
    number.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '').replaceFirst('.', ',');

/// A sentence reused in the middle of another.
String tiny(String phrase) => phrase[0].toLowerCase() + phrase.substring(1);
