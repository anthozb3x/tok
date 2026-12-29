import 'package:tok_domain/tok_domain.dart';

/// A clock that never goes back, even if the system time changes.
class SystemClock implements Clock {
  final _stopwatch = Stopwatch()..start();

  @override
  Duration get now => _stopwatch.elapsed;
}
