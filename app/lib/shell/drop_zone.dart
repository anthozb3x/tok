import 'package:desktop_drop/desktop_drop.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/import/import_view_model.dart';

/// Toute la fenêtre accepte un fichier déposé.
class DropZone extends ConsumerWidget {
  const DropZone({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) => DropTarget(
    onDragDone: (repository) {
      final files = [for (final f in repository.files) f.path];
      if (files.isNotEmpty) ref.read(importProvider.notifier).drop(files);
    },
    child: child,
  );
}
