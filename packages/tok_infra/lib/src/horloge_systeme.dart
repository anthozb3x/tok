import 'package:tok_domaine/tok_domaine.dart';

/// Une horloge qui ne recule jamais, même si l'heure du système change.
class HorlogeSysteme implements Horloge {
  final _chrono = Stopwatch()..start();

  @override
  Duration get maintenant => _chrono.elapsed;
}
