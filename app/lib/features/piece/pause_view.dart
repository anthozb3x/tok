import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:tok_design/tok_design.dart';
import 'package:tok_domain/tok_domain.dart';

import '../texts.dart';
import 'book_view.dart';
import 'piece_state.dart';
import 'piece_view_model.dart';
import 'passage_sheet.dart';

const _header = TokHeader(tab: Tab.piece);

/// The tempos offered while paused.
const _tempos = [50, 60, 70, 80, 100];

typedef _Next = (String text, VoidCallback action);

/// The shape all stops share: a big word, a sentence, something to see or adjust, three ways
/// on.
TokScreen _haltScreen({
  required String title,
  required String word,
  required String phrase,
  required List<Widget> details,
  required WalkingPiano piano,
  required PieceViewModel vm,
  required _Next other,
  required _Next main,
  TokHeader header = _header,
  Map<ShortcutActivator, VoidCallback> shortcuts = const {},
}) => TokScreen(
  title: title,
  header: header,
  top: 104,
  content: Column(
    mainAxisSize: MainAxisSize.min,
    spacing: 28,
    children: [
      ScreenTitle(word, size: 120, phrase: phrase),
      ...details,
    ],
  ),
  piano: piano,
  labels: [
    KeyLabel(pianoKey: 47, text: 'Au livre', action: vm.atBook),
    KeyLabel(pianoKey: 57, text: other.$1, action: other.$2),
    KeyLabel(pianoKey: 69, text: main.$1, main: true, action: main.$2),
  ],
  shortcuts: shortcuts,
);

TokScreen pause(LoadedPiece loaded, Paused phase, PieceViewModel vm) =>
    phase.unplugged ? _unplugged(phase, vm) : _pause(loaded, phase, vm);

TokScreen _pause(LoadedPiece loaded, Paused phase, PieceViewModel vm) => _haltScreen(
  title: 'Pause',
  word: 'Pause.',
  phrase: 'Passage ${loaded.number}, mesure ${phase.measure}. Tu reprends où tu veux.',
  details: [
    TokCard(
      width: 860,
      margins: TokCard.narrow,
      content: SettingsList(
        lines: [
          SettingLine(
            title: 'Tempo',
            hint: 'Va lentement, c’est comme ça que ça rentre.',
            review: SegmentedChoice(
              name: 'Tempo',
              choice: [for (final t in _tempos) percent(t)],
              active: _tempos.indexOf(loaded.speed.percent),
              onChoice: (i) => vm.changeSpeed(Speed(_tempos[i])),
            ),
          ),
          SettingLine(
            title: 'Mains',
            review: SegmentedChoice(
              name: 'Mains',
              choice: const ['Droite', 'Gauche', 'Les deux'],
              active: loaded.hands.index,
              onChoice: (i) => vm.changeHands(PlayedHands.values[i]),
            ),
          ),
        ],
      ),
    ),
  ],
  piano: const WalkingPiano(size: 240),
  vm: vm,
  other: ('Recommencer', vm.restart),
  main: ('Reprendre', vm.resume),
  shortcuts: {const SingleActivator(LogicalKeyboardKey.escape): vm.resume},
);

TokScreen _unplugged(Paused phase, PieceViewModel vm) => TokScreen(
  title: 'Clavier débranché',
  header: const TokHeader(tab: Tab.piece, keyboardStatus: KeyboardStatus.none),
  top: 116,
  content: Column(
    mainAxisSize: MainAxisSize.min,
    spacing: 28,
    children: [
      ScreenTitle(
        'Ton clavier est parti.',
        phrase:
            'J’ai mis en pause, rien n’est perdu. '
            'Rebranche-le et on reprend mesure ${phase.measure}.',
      ),
      const DrawnTake(unplugged: true),
    ],
  ),
  piano: const WalkingPiano(pose: PianoPose.asleep, size: 270),
  keyboard: const PlayerKeyboard(off: true),
  labels: [
    KeyLabel(pianoKey: 47, text: 'Au livre', action: vm.atBook),
    KeyLabel(pianoKey: 67, text: 'Jouer avec le clavier du PC', main: true, action: vm.resume),
  ],
);

TokScreen summary(
  LoadedPiece loaded,
  AtSummary phase,
  PieceViewModel vm, {
  required VoidCallback verify,
}) => switch (phase) {
  AtSummary(mode: Mode.take, :final result) =>
    result.score.low && loaded.doubt != null
        ? _held(loaded, phase, vm, loaded.doubt!, verify)
        : _almost(loaded, phase, vm),
  _ => _learned(loaded, phase, vm),
};

/// The take is good, but the sheet may be wrong.
TokScreen _held(
  LoadedPiece loaded,
  AtSummary phase,
  PieceViewModel vm,
  Doubt doubt,
  VoidCallback verify,
) => _haltScreen(
  title: 'Prise réussie, à vérifier',
  word: 'Bien joué.',
  phrase:
      '${percent(phase.result.score.value)}, mais je ne la grave pas : '
      'je ne suis pas sûr d’avoir bien lu la mesure ${doubt.measure}.',
  details: [RibbonCard(loaded: loaded, highlightedMeasure: doubt.measure)],
  piano: const WalkingPiano(size: 270),
  vm: vm,
  other: ('Recommencer', vm.restart),
  main: ('Vérifier la mesure ${doubt.measure}', verify),
);

TokScreen _almost(LoadedPiece loaded, AtSummary phase, PieceViewModel vm) {
  final r = phase.result;
  final measure = r.stuckMeasure;
  final mistakes = r.mistakes == 0 ? '' : ' et ${plural(r.mistakes, 'fausse note')}';
  final stuck = measure == null ? '' : ' Ça coince mesure $measure.';
  // With too many wrong notes, even playing everything is not enough.
  final need = r.correctToEngrave > r.correct ? 'il en faut ${r.correctToEngrave}' : 'c’est trop';
  return _haltScreen(
    title: 'Prise ratée',
    word: 'Presque.',
    phrase:
        '${plural(r.correct, 'note')} ${r.correct > 1 ? 'justes' : 'juste'} '
        'sur ${r.notes.length}$mistakes, $need.$stuck',
    details: [
      RibbonCard(
        loaded: loaded,
        missed: {for (final n in r.missed) n.id},
        highlightedMeasure: measure,
      ),
      if (r.missed.isNotEmpty)
        const TokText('Les notes rayées sont à revoir.', role: TextRole.note),
    ],
    piano: const WalkingPiano(pose: PianoPose.failed, size: 270),
    vm: vm,
    other: ('Tout reprendre', vm.restart),
    main: (
      measure == null ? 'Travailler le passage' : 'Travailler la mesure $measure',
      () => vm.learn(measure: measure),
    ),
  );
}

TokScreen _learned(LoadedPiece loaded, AtSummary phase, PieceViewModel vm) {
  final r = phase.result;
  final mistakes = r.mistakes == 0
      ? 'Aucune fausse note.'
      : '${plural(r.mistakes, 'fausse note')}.';
  return _haltScreen(
    title: 'Passage appris',
    header: pieceHeader(loaded, vm),
    word: 'Ça rentre.',
    phrase: '${percent(r.score.value)}. $mistakes Maintenant, fais une prise.',
    details: [RibbonCard(loaded: loaded)],
    piano: const WalkingPiano(size: 270),
    vm: vm,
    other: ('Recommencer', vm.restart),
    main: ('Faire une prise', vm.take),
  );
}

TokScreen allEngraved(LoadedPiece loaded, PieceViewModel vm, {required VoidCallback otherPiece}) {
  final disc = loaded.desk.disc;
  return TokScreen(
    title: 'Tout est gravé',
    header: _header,
    top: 108,
    inverse: true,
    content: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 64,
      children: [
        DrawnDisc(
          grooves: groovesOf(disc),
          size: 400,
          contour: true,
          trace: true,
          last: loaded.number - 1,
        ),
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 24,
          children: [
            ScreenTitle(
              'Tout est\ngravé.',
              size: 124,
              alignment: TextAlign.start,
              phrase: '${loaded.piece.title}, en entier. Joue ce morceau à quelqu’un.',
            ),
            SizedBox(
              width: 620,
              child: Wrap(
                spacing: 32,
                runSpacing: 12,
                children: [
                  for (final MapEntry(key: p, value: groove) in disc.grooves.entries)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TokText('Passage $p', role: TextRole.note),
                        TokText(percent(groove.take.score.value), role: TextRole.figure),
                      ],
                    ),
                ],
              ),
            ),
          ],
        ),
      ],
    ),
    piano: const WalkingPiano(pose: PianoPose.jump, size: 230),
    keyboard: const PlayerKeyboard(wave: true),
    labels: [
      KeyLabel(pianoKey: 52, text: 'Réécouter mes prises', action: vm.replayTakes),
      KeyLabel(pianoKey: 67, text: 'Choisir un autre morceau', main: true, action: otherPiece),
    ],
  );
}
