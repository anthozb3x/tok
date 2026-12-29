import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:tok_design/tok_design.dart';

/// Un composant de la galerie, dans tous ses états.
typedef Showcase = ({Size size, bool inverse, Widget child});

Showcase _showcase(double l, double h, Widget child, {bool inverse = false}) =>
    (size: Size(l, h), inverse: inverse, child: child);

void _nothing() {}
Groove _groove(int seed) => [for (var i = 0; i < 15; i++) ((i * 7 + seed * 5) % 10) / 10];
Widget _row(List<Widget> children) =>
    Row(mainAxisSize: MainAxisSize.min, spacing: 24, children: children);
Widget _stack(List<Widget> children) =>
    Column(mainAxisSize: MainAxisSize.min, spacing: 24, children: children);

/// Toutes les vitrines. Absente de l'app : elle sert aux tests d'image.
final gallery = <String, Showcase>{
  'tok_logo': _showcase(420, 120, _row(const [TokLogo(), TokLogo(size: 200)])),
  'walking_piano': _showcase(
    1500,
    200,
    _row([for (final p in PianoPose.values) WalkingPiano(pose: p, size: 180)]),
  ),
  'tok_header': _showcase(
    1440,
    300,
    _stack(const [
      TokHeader(tab: Tab.piece, tempo: 70, keyboardStatus: KeyboardStatus.connected),
      TokHeader(tab: Tab.settings),
      TokHeader(navigation: false, keyboardStatus: KeyboardStatus.found),
    ]),
  ),
  'drawn_keyboard': _showcase(
    1440,
    840,
    _stack(const [
      DrawnKeyboard(
        states: {64: PianoKeyState.toPlay, 66: PianoKeyState.toPlay},
        pressed: {48, 49},
      ),
      DrawnKeyboard(
        span: KeySpan(53, 15),
        states: {65: PianoKeyState.toPlay, 69: PianoKeyState.wrong, 70: PianoKeyState.wrong},
        names: {60: 'do', 62: 'ré', 65: 'fa', 68: 'la b'},
      ),
      DrawnKeyboard(off: true),
    ]),
  ),
  'key_label': _showcase(
    1440,
    420,
    const TokScreen(
      title: 'Étiquettes',
      labels: [
        KeyLabel(pianoKey: 40, text: 'Page d’avant', action: _nothing),
        KeyLabel(pianoKey: 47, text: 'Page d’après', action: _nothing),
        KeyLabel(pianoKey: 60, text: 'Apprendre', main: true, action: _nothing),
      ],
    ),
  ),
  'falling_note': _showcase(
    800,
    300,
    const NotesLane(
      span: KeySpan(60, 8),
      notes: [
        FallingNote(pianoKey: 60, position: 20, name: 'do', toPlay: true),
        FallingNote(pianoKey: 64, position: 100, name: 'mi'),
        FallingNote(pianoKey: 66, position: 180, name: 'fa#'),
      ],
    ),
  ),
  'drawn_disc': _showcase(
    1000,
    240,
    _row([
      const DrawnDisc(grooves: [null, null, null, null]),
      DrawnDisc(grooves: [_groove(1), null, null, null]),
      DrawnDisc(grooves: [for (var i = 0; i < 4; i++) _groove(i)]),
      DrawnDisc(grooves: [for (var i = 0; i < 12; i++) i < 9 ? _groove(i) : null], size: 100),
    ]),
  ),
  'open_book': _showcase(
    1000,
    420,
    const OpenBook(left: TokText('Gauche'), right: TokText('Droite')),
  ),
  'drawn_sheet': _showcase(
    1000,
    500,
    DrawnSheet(
      drawing: readVerovioDrawing(
        File('../../app/assets/morceaux/ode-a-la-joie/ruban/02.svg').readAsStringSync(),
      ),
      description: 'Passage 2',
      ribbon: true,
      states: {
        for (var i = 20; i < 25; i++) 'n$i': NoteState.played,
        'n26': NoteState.toPlay,
        'n27': NoteState.missed,
        'n28': NoteState.doubtful,
      },
      steps: const ['n26'],
    ),
  ),
  'tok_text': _showcase(
    500,
    300,
    _stack([for (final e in TextRole.values) TokText('Écriture ${e.name}', role: e)]),
  ),
  'disc_crate': _showcase(
    1200,
    320,
    DiscCrate(
      number: 40,
      chosen: 1,
      sleeve: (i) =>
          (title: 'Morceau $i', shape: SleeveShape.values[i % 6], grooves: [_groove(i), null]),
      onChoice: (_) {},
    ),
  ),
  'format_card': _showcase(
    1100,
    340,
    _row([
      for (final f in FileFormat.values)
        FormatCard(format: f, title: 'Format', hint: 'Une aide\n.${f.name}', action: _nothing),
    ]),
  ),
  'dashed_frame': _showcase(
    600,
    240,
    _row(const [DashedFrame.empty(), DashedFrame(radius: 30, child: TokText('Une place'))]),
  ),
  'sheet_being_read': _showcase(
    1300,
    340,
    const SheetBeingRead(progress: 0.6, description: 'Lecture en cours'),
  ),
  'beat_boxes': _showcase(
    600,
    240,
    _stack(const [
      BeatBoxes(found: 3.5, expected: 4),
      BeatBoxes(found: 5, expected: 4),
      BeatBoxes(found: 11, expected: 12),
    ]),
  ),
  'editable_measure': _showcase(
    1240,
    260,
    TokCard(
      content: _row([
        for (final low in [false, true])
          EditableMeasure(
            low: low,
            beats: 6,
            chosen: 1,
            onChoice: (_) {},
            notes: [
              (midi: low ? 48 : 67, start: 0, duration: 1, name: 'a'),
              (midi: low ? 54 : 78, start: 1, duration: 1.5, name: 'b'),
              (midi: null, start: 2.5, duration: 0.5, name: 'silence'),
              (midi: low ? 36 : 60, start: 3, duration: 0.25, name: 'c'),
              (midi: low ? 60 : 84, start: 3.5, duration: 0.5, name: 'd'),
              (midi: null, start: 4, duration: 1, name: 'silence'),
              (midi: low ? 43 : 64, start: 5, duration: 2, name: 'e'),
            ],
          ),
      ]),
    ),
  ),
  'figure_button': _showcase(
    640,
    180,
    TokCard(
      content: _row([
        for (final (duration, name) in [
          (4.0, 'Ronde'),
          (2.0, 'Blanche'),
          (1.0, 'Noire'),
          (0.5, 'Croche'),
        ])
          FigureButton(duration: duration, name: name, chosen: duration == 1, action: _nothing),
      ]),
    ),
  ),
  'glasses': _showcase(1040, 260, _row(const [Glasses(), Glasses(progress: 0.6)])),
  'blurry_photo': _showcase(460, 260, const BlurryPhoto()),
  'page_row': _showcase(
    760,
    400,
    PageRow(
      pages: const [
        PhotoPage(title: 'Page 1', image: '/absente'),
        PhotoPage(title: 'Page 2', image: '/absente'),
        PhotoPage(title: 'Page 3', image: '/absente', warning: 'trop sombre'),
      ],
      onMove: (_, _) {},
      onRemove: (_) {},
    ),
  ),
  'piano_week': _showcase(
    620,
    320,
    const TokCard(
      width: 600,
      content: PianoWeek(
        days: [
          (name: 'lun.', minutes: 20, time: '20 min'),
          (name: 'mar.', minutes: 0, time: '0 min'),
          (name: 'mer.', minutes: 1, time: '1 min'),
          (name: 'jeu.', minutes: 60, time: '60 min'),
        ],
      ),
    ),
  ),
  'piece_line': _showcase(
    520,
    160,
    TokCard(
      width: 470,
      content: PieceLine(
        title: 'Ode à la joie',
        detail: '1 passage sur 4',
        grooves: [_groove(1), null],
        action: _nothing,
      ),
    ),
  ),
  'settings_menu': _showcase(
    300,
    300,
    SettingsMenu(
      title: 'Réglages',
      pages: const ['Clavier', 'Son', 'Jeu'],
      open: 1,
      onChoice: (_) {},
    ),
  ),
  'text_list': _showcase(
    1200,
    260,
    const TextList(
      height: 160,
      texts: [(title: 'Onest', text: 'SIL Open Font License'), (title: 'Tok', text: 'AGPL-3.0')],
    ),
  ),
  'sleeve': _showcase(1320, 230, _row([for (final f in SleeveShape.values) Sleeve(shape: f)])),
  'photo_page': _showcase(
    520,
    340,
    _row(const [
      PhotoPage(title: 'Page 1', image: '/absente'),
      PhotoPage(title: 'Page 2', image: '/absente', warning: 'trop sombre'),
    ]),
  ),
  'drawn_take': _showcase(
    1000,
    440,
    _row(const [DrawnTake(direction: Axis.vertical), DrawnTake(unplugged: true)]),
  ),
  'groove_background': _showcase(600, 400, const GrooveBackground()),
  'setting_line': _showcase(
    900,
    260,
    const TokCard(
      width: 820,
      margins: TokCard.narrow,
      content: SettingsList(
        lines: [
          SettingLine(
            title: 'Métronome',
            hint: 'Un clic à chaque temps',
            review: Toggle(name: 'Métronome', active: true),
          ),
          SettingLine(
            title: 'Volume',
            review: TokCursor(name: 'Volume', value: 0.7),
          ),
        ],
      ),
    ),
  ),
  'segmented_choice': _showcase(
    600,
    140,
    const TokCard(
      content: SegmentedChoice(name: 'Mains', choice: ['Droite', 'Gauche', 'Les deux'], active: 1),
    ),
  ),
  'toggle': _showcase(
    260,
    120,
    _row(const [Toggle(name: 'Oui', active: true), Toggle(name: 'Non', active: false)]),
  ),
  'tok_button': _showcase(
    700,
    120,
    _row(const [
      TokButton('Plein', style: TokButtonStyle.full, action: _nothing),
      TokButton('Clair', style: TokButtonStyle.light, action: _nothing),
      TokButton('Simple', action: _nothing),
      TokButton.round('Rond', icon: Text('+'), style: TokButtonStyle.full, action: _nothing),
    ]),
  ),
  'tok_button_inverted': _showcase(
    400,
    120,
    _row(const [
      TokButton('Plein', style: TokButtonStyle.full, action: _nothing),
      TokButton('Simple', action: _nothing),
    ]),
    inverse: true,
  ),
  'tok_card': _showcase(500, 200, const TokCard(content: TokText('Une carte'))),
  'tok_text_field': _showcase(
    600,
    240,
    _stack(const [
      TokTextField(caption: 'Titre', value: 'Valse du dimanche', size: 38),
      TokTextField(caption: 'Compositeur', value: 'À compléter'),
    ]),
  ),
  'tok_cursor': _showcase(
    400,
    200,
    _stack(const [
      TokCursor(name: 'Zéro', value: 0),
      TokCursor(name: 'Volume', value: 0.7),
      TokCursor(name: 'Plein', value: 1),
    ]),
  ),
  'screen_title': _showcase(
    1100,
    260,
    const ScreenTitle('Joue la bonne note.', above: 'Mesure 12', phrase: 'Appuie sur ton clavier.'),
  ),
  'tok_screen': _showcase(
    1440,
    900,
    const TokScreen(
      title: 'Bienvenue',
      header: TokHeader(navigation: false),
      top: 132,
      content: ScreenTitle(
        'Apprends un vrai morceau.',
        size: 112,
        phrase: 'Passage par passage, sur ton clavier. Moi, je marche au tempo.',
      ),
      piano: WalkingPiano(pose: PianoPose.walking, size: 500),
      pianoCentered: true,
      labels: [KeyLabel(pianoKey: 83, text: 'Commencer', main: true, action: _nothing)],
    ),
  ),
  'tok_screen_inverted': _showcase(
    1440,
    900,
    TokScreen(
      title: 'Passage gravé',
      inverse: true,
      header: const TokHeader(tab: Tab.piece, tempo: 70),
      content: _stack(const [
        ScreenTitle('2 sur 4', size: 92, note: 'passages gravés'),
        OpenBook(left: TokText('Passage 2'), right: TokText('Partition')),
      ]),
      piano: const WalkingPiano(pose: PianoPose.jump),
      labels: const [KeyLabel(pianoKey: 60, text: 'Passage suivant', main: true, action: _nothing)],
    ),
  ),
};
