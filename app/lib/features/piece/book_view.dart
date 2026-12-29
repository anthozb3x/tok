import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:tok_design/tok_design.dart';
import 'package:tok_domain/tok_domain.dart' hide Groove;

import '../texts.dart';
import 'piece_state.dart';
import 'piece_view_model.dart';
import 'passage_sheet.dart';

/// Le livre : un passage par double page.
/// [horsClavier] notes demandent une touche que le clavier du joueur n'a pas.
TokScreen book(
  LoadedPiece loaded,
  PieceViewModel vm, {
  required VoidCallback verify,
  int offKeyboard = 0,
}) => TokScreen(
  title: '${loaded.piece.title}, passage ${loaded.number}',
  header: pieceHeader(loaded, vm),
  content: _Content(
    loaded: loaded,
    message: loaded.doubt != null
        ? 'Une mesure est à vérifier avant de graver ce passage.'
        : offKeyboard == 0
        ? null
        : 'Ton clavier est trop court pour ce passage : il manque la touche '
              'de ${plural(offKeyboard, 'note')}.',
  ),
  corner: [
    if (loaded.doubt case final doubt?)
      TokButton('Vérifier la mesure ${doubt.measure}', style: TokButtonStyle.light, action: verify),
  ],
  piano: const WalkingPiano(),
  labels: [
    KeyLabel(pianoKey: 40, text: 'Page d’avant', action: vm.previousPage),
    KeyLabel(pianoKey: 47, text: 'Page d’après', action: vm.nextPage),
    KeyLabel(pianoKey: 53, text: 'Écouter', action: vm.listen),
    KeyLabel(pianoKey: 60, text: 'Apprendre', main: true, action: vm.learn),
    KeyLabel(pianoKey: 67, text: 'Prise', main: true, action: vm.take),
    KeyLabel(pianoKey: 74, text: loaded.hands.text, action: vm.changeHands),
  ],
  shortcuts: {
    const SingleActivator(LogicalKeyboardKey.arrowLeft): vm.previousPage,
    const SingleActivator(LogicalKeyboardKey.arrowRight): vm.nextPage,
  },
);

/// Une prise vient d'être gravée : le même livre, sur fond d'encre.
TokScreen engraved(LoadedPiece loaded, EngravedTake phase, PieceViewModel vm) {
  final best = phase.best;
  return TokScreen(
    title: 'Passage ${loaded.number} gravé',
    header: pieceHeader(loaded, vm),
    inverse: true,
    content: _Content(
      loaded: loaded,
      trace: true,
      message: best == null
          ? null
          : '${percent(phase.take.score.value)} cette fois. Ta meilleure prise reste : '
                '${percent(best.score.value)}.',
    ),
    piano: const WalkingPiano(pose: PianoPose.jump),
    keyboard: const PlayerKeyboard(wave: true),
    labels: [KeyLabel(pianoKey: 60, text: 'Passage suivant', main: true, action: vm.nextPassage)],
  );
}

TokHeader pieceHeader(LoadedPiece loaded, PieceViewModel vm) =>
    TokHeader(tab: Tab.piece, tempo: loaded.speed.percent, onTempo: vm.changeSpeed);

/// Les sillons du disque, un par passage.
List<Groove?> groovesOf(Disc disc) => [
  for (var p = 1; p <= disc.passages; p++)
    if (disc.take(p) case final take?) [for (final i in take.velocities) i.value] else null,
];

class _Content extends StatelessWidget {
  const _Content({required this.loaded, this.trace = false, this.message});

  final LoadedPiece loaded;
  final bool trace;
  final String? message;

  @override
  Widget build(BuildContext context) {
    final disc = loaded.desk.disc;
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 28,
      children: [
        ScreenTitle(
          '${disc.engraved} sur ${disc.passages}',
          size: 92,
          note: loaded.message ?? message ?? 'passages gravés',
        ),
        OpenBook(
          number: loaded.number,
          left: _PassagePage(loaded: loaded, trace: trace),
          right: PassageSheet(loaded: loaded),
        ),
      ],
    );
  }
}

class _PassagePage extends StatelessWidget {
  const _PassagePage({required this.loaded, required this.trace});

  final LoadedPiece loaded;
  final bool trace;

  @override
  Widget build(BuildContext context) {
    final passage = loaded.passage;
    final take = loaded.desk.disc.take(loaded.number);
    final measures = passage.first == passage.last
        ? 'Mesure ${passage.first}'
        : 'Mesures ${passage.first} à ${passage.last}';
    return Stack(
      fit: StackFit.expand,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TokText('Passage ${loaded.number}', role: TextRole.title, size: 50),
            TokText('$measures\n${(take?.hands ?? loaded.hands).text}', role: TextRole.note),
            const Spacer(),
            // Le disque prend l'autre moitié de la page.
            SizedBox(
              width: 172,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.bottomLeft,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TokText(
                      take == null ? 'À graver' : percent(take.score.value),
                      role: TextRole.figure,
                    ),
                    TokText(take == null ? 'aucune prise' : 'de notes justes', role: TextRole.note),
                  ],
                ),
              ),
            ),
          ],
        ),
        Align(
          alignment: Alignment.bottomRight,
          child: DrawnDisc(
            grooves: groovesOf(loaded.desk.disc),
            last: take == null ? null : loaded.number - 1,
            trace: trace,
          ),
        ),
      ],
    );
  }
}
