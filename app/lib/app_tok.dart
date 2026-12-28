import 'package:flutter/widgets.dart';
import 'package:tok_design/tok_design.dart';

class AppTok extends StatelessWidget {
  const AppTok({super.key});

  @override
  Widget build(BuildContext context) => WidgetsApp(
    title: 'Tok',
    color: Tons.papier,
    debugShowCheckedModeBanner: false,
    builder: (_, _) => const ColoredBox(color: Tons.papier),
  );
}
