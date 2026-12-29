import 'dart:async';
import 'dart:io';

import 'package:tok_domain/tok_domain.dart';
import 'package:tok_infra/tok_infra.dart';

class FakeClock implements Clock {
  @override
  Duration now = const Duration(hours: 1);
}

class FakeCalendar implements Calendar {
  @override
  DateTime today = DateTime(2026, 12, 29, 18);
}

/// Le clavier et la souris des tests : on joue en appelant [jouer].
class FakeSource implements NoteSource {
  FakeSource(this._clock);
  final Clock _clock;
  final _gestures = StreamController<Gesture>.broadcast(sync: true);

  @override
  Stream<Gesture> get gestures => _gestures.stream;

  void press(int midi, [Force force = Force.average]) =>
      _gestures.add(NotePlayed(_clock.now, Pitch(midi), force, pressed: true));
  void release(int midi) => _gestures.add(NotePlayed.released(_clock.now, Pitch(midi)));
}

class FakePcKeyboard implements MutableSource {
  @override
  bool active = true;
  @override
  Stream<Gesture> get gestures => const Stream.empty();
}

class FakeInput implements MidiInput {
  final _events = StreamController<HardwareEvent>.broadcast(sync: true);
  @override
  List<MidiKeyboard> keyboards = const [MidiKeyboard('a', 'Clavier A')];
  @override
  MidiKeyboard? active = const MidiKeyboard('a', 'Clavier A');

  @override
  Stream<HardwareEvent> get events => _events.stream;
  @override
  Stream<Gesture> get gestures => const Stream.empty();

  void unplug() {
    final gone = active!;
    active = null;
    keyboards = const [];
    _events.add(KeyboardUnplugged(gone));
  }

  void plugIn([MidiKeyboard keyboard = const MidiKeyboard('a', 'Clavier A')]) {
    active = keyboard;
    keyboards = [keyboard];
    _events.add(KeyboardPlugged(keyboard));
  }

  @override
  Future<void> open({String? preferred}) async {}
  @override
  Future<void> choose(MidiKeyboard keyboard) async => active = keyboard;
  @override
  Future<void> close() async {}
}

class FakeSound implements SoundOutput {
  final played = <(int, double)>[];
  final clicks = <bool>[];
  double? volume;
  String? output;
  SoundState state = SoundState.ready;

  @override
  Voice? play(Pitch pitch, Force force) {
    played.add((pitch.midi, force.value));
    return Voice(played.length);
  }

  @override
  void beat({required bool first}) => clicks.add(first);
  @override
  void release(Voice voice) {}
  @override
  void adjust(double volume) => this.volume = volume;
  @override
  Duration get buffer => const Duration(milliseconds: 6);
  @override
  List<String> get outputs => const ['Haut-parleurs', 'Casque'];
  @override
  Future<void> chooseOutput(String? name) async => output = name;
  @override
  Future<SoundState> prepare() async => state;
  @override
  Future<void> close() async {}
}

class InMemorySettings implements SettingsRepository {
  Settings kept = const Settings();
  @override
  Future<Settings> read() async => kept;
  @override
  Future<void> keep(Settings settings) async => kept = settings;
}

class InMemoryProgress implements ProgressRepository {
  final discs = <PieceId, Disc>{};
  PlayTime played = const PlayTime();
  PieceId? last;

  @override
  List<String> damaged = [];
  @override
  Future<Disc> read(PieceId id, {required int passages}) async =>
      discs[id]?.withPassages(passages) ?? Disc(passages);
  @override
  Future<void> keep(PieceId id, Disc disc) async => discs[id] = disc;
  @override
  Future<void> forget(PieceId id) async => discs.remove(id);
  @override
  Future<PlayTime> playTime() async => played;
  @override
  Future<void> addTime(DateTime date, Duration duration) async =>
      played = played.add(date, duration);
  @override
  Future<PieceId?> lastPiece() async => last;
  @override
  Future<void> holdLast(PieceId id) async => last = id;
}

const odeId = PieceId('ode-a-la-joie');

/// L'Ode à la joie livrée avec l'app.
OpenedPiece readOde({bool drawings = true}) {
  const folder = 'assets/morceaux/ode-a-la-joie';
  List<String> read(String kind) => [
    for (var i = 1; i <= 4; i++) File('$folder/$kind/0$i.svg').readAsStringSync(),
  ];
  return OpenedPiece(
    id: odeId,
    piece: readPieceJson(File('$folder/morceau.json').readAsStringSync()).piece,
    drawings: drawings
        ? PieceDrawings(ribbons: read('ruban'), pages: read('passages'))
        : const PieceDrawings(),
  );
}

PieceCard cardOf(OpenedPiece o) => PieceCard(
  id: o.id,
  title: o.piece.title,
  composer: o.piece.composer,
  measures: o.piece.measures.length,
  passages: o.piece.passages.length,
  hands: o.piece.hands.length,
  doubts: o.checkup.toVerify.length,
  onPaper: o.photos.isNotEmpty,
);

class FakeJob implements Job {
  final _stageProgress = StreamController<StageProgress>.broadcast(sync: true);
  final _end = Completer<ImportFailure?>();

  void advance(int done, int total, {String stage = 'dessin'}) =>
      _stageProgress.add((stage: stage, done: done, total: total));
  void finish([FailureReason? reason]) =>
      _end.complete(reason == null ? null : ImportFailure(reason));

  @override
  Stream<StageProgress> get stageProgress => _stageProgress.stream;
  @override
  Future<ImportFailure?> get end => _end.future;
  @override
  void cancel() => finish(FailureReason.cancelled);
}

class FakeModule extends FakeDownload implements PhotoModule {
  @override
  bool installed = true;
  @override
  bool published = true;
  @override
  int get size => 355 * 1000 * 1000;
  @override
  List<String> get command => const ['lecteur'];

  int requests = 0;

  @override
  Download download() {
    requests++;
    return restart();
  }

  @override
  void finish([DownloadFailure? failure]) {
    installed = failure == null;
    super.finish(failure);
  }
}

/// Une release prête à l'emploi. Rien ne sort de la mémoire.
class FakeUpdater extends FakeDownload implements Updater {
  NewVersion? published;
  bool installerOpens = true;
  int searches = 0;
  int requests = 0;
  final installed = <Version>[];

  @override
  Future<NewVersion?> search() async {
    searches++;
    return published;
  }

  @override
  Download download(NewVersion newVersion) {
    requests++;
    return restart();
  }

  @override
  Future<bool> install(NewVersion newVersion) async {
    installed.add(newVersion.version);
    return installerOpens;
  }
}

/// Un téléchargement que le test fait avancer et finir.
class FakeDownload implements Download {
  final _progress = StreamController<double>.broadcast(sync: true);
  Completer<DownloadFailure?> _end = Completer();

  Download restart() {
    _end = Completer();
    return this;
  }

  void advance(double part) => _progress.add(part);
  void finish([DownloadFailure? failure]) => _end.complete(failure);

  @override
  Stream<double> get progress => _progress.stream;
  @override
  Future<DownloadFailure?> get end => _end.future;
  @override
  void cancel() => finish(DownloadFailure.cancelled);
}

/// Une photo est bonne, sauf si son nom dit le contraire.
class FakeExaminer implements PhotoExaminer {
  @override
  Future<PhotoExamination?> examine(String path) async => path.contains('abimee')
      ? null
      : PhotoExamination(
          shortSide: path.contains('petite') ? 300 : 2000,
          brightness: path.contains('sombre') ? 0.2 : 0.9,
          sharpness: path.contains('floue') ? 0.05 : 0.8,
        );
}

class FakePicker implements FilesPicker {
  String? response;
  List<String> extensions = const [];
  @override
  Future<String?> choose({required String what, required List<String> extensions}) async {
    this.extensions = extensions;
    return response;
  }
}

class FakeOpener implements Opener {
  final opened = <String>[];
  @override
  Future<void> folder(String path) async => opened.add(path);
  @override
  Future<void> address(String url) async => opened.add(url);
}

class InMemoryPieces implements PieceRepository {
  InMemoryPieces(Iterable<OpenedPiece> pieces) : opened = {for (final m in pieces) m.id: m};

  final Map<PieceId, OpenedPiece> opened;
  late final cards = {for (final m in opened.values) m.id: cardOf(m)};

  @override
  String get folder => '/donnees';
  @override
  Future<List<PieceCard>> list() async => cards.values.toList();
  @override
  Future<OpenedPiece?> open(PieceId id) async => opened[id];
  @override
  Future<PieceCard?> alreadyThere(String file) async => file.contains('ode') ? cards[odeId] : null;

  /// L'import en cours : le test décide de son avancement et de sa fin.
  FakeJob? job;
  String? replaced;

  List<String> readPhotos = const [];
  Checkup photosCheckup = const Checkup();

  @override
  ImportRunning addPhotos(List<String> photos, {required List<String> reader}) {
    readPhotos = photos;
    final t = job = FakeJob();
    return ImportRunning(
      job: t,
      result: t.end.then<AdditionResult>((failure) {
        if (failure != null) return AdditionFailed(failure);
        final ode = readOde();
        const id = PieceId('partition');
        opened[id] = OpenedPiece(
          id: id,
          piece: ode.piece,
          drawings: ode.drawings,
          checkup: photosCheckup,
          photos: photos,
        );
        return PieceAdded(cards[id] = cardOf(opened[id]!));
      }),
    );
  }

  @override
  ImportRunning add(String file, {PieceId? replaced}) {
    final t = job = FakeJob();
    this.replaced = replaced?.value;
    return ImportRunning(
      job: t,
      result: t.end.then<AdditionResult>((failure) {
        if (failure != null) return AdditionFailed(failure);
        final id = replaced ?? const PieceId('valse');
        final ode = readOde();
        opened[id] = OpenedPiece(id: id, piece: ode.piece, drawings: ode.drawings);
        return PieceAdded(cards[id] = cardOf(opened[id]!));
      }),
    );
  }

  @override
  Future<void> rename(PieceId id, {required String title, required String composer}) async {
    final f = cards[id]!;
    cards[id] = PieceCard(
      id: id,
      title: title,
      composer: composer,
      measures: f.measures,
      passages: f.passages,
      hands: f.hands,
    );
  }

  @override
  Future<void> delete(PieceId id) async => cards.remove(id);
  final corrections = <(int, List<Correction>)>[];
  ImportFailure? correctionFailure;

  @override
  Future<void> keepCheckup(PieceId id, Checkup checkup) async =>
      opened[id] = opened[id]!.withCheckup(checkup);
  @override
  Future<ImportFailure?> correct(
    PieceId id, {
    required int measure,
    required List<Correction> gestures,
  }) async {
    if (correctionFailure != null) return correctionFailure;
    corrections.add((measure, gestures));
    final o = opened[id]!;
    opened[id] = o.withCheckup(
      Checkup([
        for (final d in o.checkup.doubts) d.measure == measure ? d.using(DoubtStatus.corrected) : d,
      ]),
    );
    return null;
  }

  @override
  Future<ImportFailure?> undoCorrection(PieceId id) async {
    corrections.removeLast();
    return null;
  }

  @override
  Future<void> installExamples({bool still = false}) async {
    if (still) opened[odeId] = readOde();
    if (still) cards[odeId] = cardOf(opened[odeId]!);
  }
}
