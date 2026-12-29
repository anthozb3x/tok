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
      final premier = depot.files.firstOrNull;
      if (premier != null) ref.read(importProvider.notifier).proposer(premier.path);
    },
    child: enfant,
  );
}
