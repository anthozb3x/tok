import 'package:tok_domain/tok_domain.dart';

/// Une horloge qui ne recule jamais, même si l'heure du système change.
class SystemClock implements Clock {
  final _stopwatch = Stopwatch()..start();

  @override
  Duration get now => _stopwatch.elapsed;
}
