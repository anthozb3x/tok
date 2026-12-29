import 'package:desktop_drop/desktop_drop.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../fonctions/import/import_view_model.dart';

/// Toute la fenêtre accepte un fichier déposé.
class ZoneDeDepot extends ConsumerWidget {
  const ZoneDeDepot({super.key, required this.enfant});

  final Widget enfant;

  @override
  Widget build(BuildContext context, WidgetRef ref) => DropTarget(
    onDragDone: (depot) {
      final fichiers = [for (final f in depot.files) f.path];
      if (fichiers.isNotEmpty) ref.read(importProvider.notifier).deposer(fichiers);
    },
    child: enfant,
  );
}
