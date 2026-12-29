import 'package:tok_design/translation.dart';
import 'package:tok_domain/tok_domain.dart';

/// The bits of sentences several screens share.
String passagesEngraved(int engraved, int total) =>
    trn(engraved, '{0} passage of {1}', '{0} passages of {1}', [total]);

String percent(int value) => tr('{0}%', [value]);

/// "fa", "do and mi", "do, mi and sol".
String enumerate(Iterable<String> words) {
  final list = words.toList();
  if (list.length < 2) return list.join();
  return tr('{0} and {1}', [list.take(list.length - 1).join(', '), list.last]);
}

/// The name to tell the user, even if they chose not to write names on the keys.
String spokenName(Pitch h, NoteNames names) =>
    h.name(names == NoteNames.none ? NoteNames.french : names);

/// A started minute counts: playing thirty seconds is not "0 min".
int minutes(Duration duration) => (duration.inSeconds / 60).ceil();

/// "45 min", "2 h 10".
String duration(Duration duration) {
  final total = minutes(duration);
  if (total < 60) return tr('{0} min', [total]);
  return '${total ~/ 60} h ${(total % 60).toString().padLeft(2, '0')}';
}

/// "3.5", "4", "0.33".
String decimal(double number) =>
    number.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '').replaceFirst('.', tr('.'));

/// A sentence reused in the middle of another.
String inSentence(String phrase) => phrase[0].toLowerCase() + phrase.substring(1);
