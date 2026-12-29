import 'dart:async';

import 'package:flutter/widgets.dart';

import '../base/svg_path.dart';
import '../base/inking.dart';
import '../base/shapes.g.dart';
import '../base/dimensions.dart';
import 'painted_shape.dart';

enum PianoPose { waiting, walking, step, running, jump, asleep, failed }

/// Le personnage. En [Pose.marche], il change de pied à chaque temps.
class WalkingPiano extends StatefulWidget {
  const WalkingPiano({
    super.key,
    this.pose = PianoPose.waiting,
    this.tempo = 70,
    this.size = Dimensions.piano,
  });

  final PianoPose pose;

  /// En temps par minute.
  final double tempo;
  final double size;

  @override
  State<WalkingPiano> createState() => _WalkingPianoState();
}

class _WalkingPianoState extends State<WalkingPiano> {
  Timer? _timer;
  bool _otherFoot = false;

  bool get _still => durationIn(context, Motions.page) == Duration.zero;

  void _adjust() {
    _timer?.cancel();
    _timer = null;
    _otherFoot = false;
    if (widget.pose != PianoPose.walking || _still) return;
    _timer = Timer.periodic(
      Duration(microseconds: (60e6 / widget.tempo).round()),
      (_) => setState(() => _otherFoot = !_otherFoot),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _adjust();
  }

  @override
  void didUpdateWidget(WalkingPiano old) {
    super.didUpdateWidget(old);
    if (old.pose != widget.pose || old.tempo != widget.tempo) _adjust();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pose = _still
        ? PianoPose.waiting
        : _otherFoot
        ? PianoPose.step
        : widget.pose;
    return DrawnPose(pose: pose, size: widget.size);
  }
}

/// Une seule pose, immobile.
class DrawnPose extends StatelessWidget {
  const DrawnPose({super.key, required this.pose, required this.size});

  final PianoPose pose;
  final double size;

  static final _paths = <PianoPose, Path>{};

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: Size(size, size * 304 / 400),
      painter: PaintedShape(
        path: _paths[pose] ??= readSvgPath(posePaths[pose.name]!, filling: PathFillType.evenOdd),
        box: const Rect.fromLTWH(-80, -34, 400, 304),
        tone: Inking.stroke(context),
      ),
    ),
  );
}
