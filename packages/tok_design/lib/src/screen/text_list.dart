import 'package:flutter/widgets.dart';

import 'tok_card.dart';
import 'screen_title.dart';

/// A text and its title.
typedef LongText = ({String title, String text});

/// Long texts to scroll through, like licenses.
class TextList extends StatelessWidget {
  const TextList({super.key, required this.texts, this.height = 380});

  final List<LongText> texts;
  final double height;

  @override
  Widget build(BuildContext context) => TokCard(
    width: 1120,
    content: SizedBox(
      height: height,
      child: ListView.separated(
        itemCount: texts.length,
        separatorBuilder: (_, _) => const SizedBox(height: 24),
        itemBuilder: (_, i) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TokText(texts[i].title, role: TextRole.loud),
            TokText(texts[i].text, role: TextRole.note),
          ],
        ),
      ),
    ),
  );
}
