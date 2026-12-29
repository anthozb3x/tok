import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tok_application/tok_application.dart';
import 'package:tok_domain/tok_domain.dart';

/// Ce dont les ViewModels ont besoin. `composition/` donne les vraies implémentations,
/// les tests donnent des fausses.
Never _mustProvide(Ref _) => throw UnimplementedError('service non fourni');

final clockProvider = Provider<Clock>(_mustProvide);
final calendarProvider = Provider<Calendar>(_mustProvide);
final noteSourceProvider = Provider<NoteSource>(_mustProvide);
final midiInputProvider = Provider<MidiInput>(_mustProvide);
final soundOutputProvider = Provider<SoundOutput>(_mustProvide);
final settingsRepositoryProvider = Provider<SettingsRepository>(_mustProvide);
final startSettingsProvider = Provider<Settings>((_) => const Settings());
final pieceRepositoryProvider = Provider<PieceRepository>(_mustProvide);
final progressRepositoryProvider = Provider<ProgressRepository>(_mustProvide);

final pcKeyboardProvider = Provider<MutableSource>(_mustProvide);

/// Le chargement du piano, commencé au lancement.
final soundPreparationProvider = FutureProvider<SoundState>(_mustProvide);

final applySettingsProvider = Provider(
  (ref) => ApplySettings(
    ref.watch(instrumentProvider),
    ref.watch(soundOutputProvider),
    ref.watch(pcKeyboardProvider),
  ),
);
final instrumentProvider = Provider((ref) => Instrument(ref.watch(soundOutputProvider)));
final playNotesProvider = Provider((ref) => PlayNotes(ref.watch(instrumentProvider)));
final prepareSessionProvider = Provider((ref) => PrepareSession(ref.watch(clockProvider)));
final openPieceProvider = Provider(
  (ref) => OpenPiece(ref.watch(pieceRepositoryProvider), ref.watch(progressRepositoryProvider)),
);
final engraveTakeProvider = Provider(
  (ref) => EngraveTake(ref.watch(progressRepositoryProvider), ref.watch(calendarProvider)),
);
final countPlayTimeProvider = Provider(
  (ref) => CountPlayTime(ref.watch(progressRepositoryProvider), ref.watch(calendarProvider)),
);

final pickerProvider = Provider<FilesPicker>(_mustProvide);
final openerProvider = Provider<Opener>(_mustProvide);

/// `null` là où Tok ne sait pas se mettre à jour.
final updaterProvider = Provider<Updater?>(_mustProvide);
final photoModuleProvider = Provider<PhotoModule>(_mustProvide);
final examinerProvider = Provider<PhotoExaminer>(_mustProvide);

final addPieceProvider = Provider(
  (ref) => AddPiece(ref.watch(pieceRepositoryProvider), ref.watch(progressRepositoryProvider)),
);
final correctMeasureProvider = Provider(
  (ref) =>
      CorrectMeasure(ref.watch(pieceRepositoryProvider), ref.watch(progressRepositoryProvider)),
);
final listRepertoireProvider = Provider(
  (ref) =>
      ListRepertoire(ref.watch(pieceRepositoryProvider), ref.watch(progressRepositoryProvider)),
);
final deletePieceProvider = Provider(
  (ref) => DeletePiece(ref.watch(pieceRepositoryProvider), ref.watch(progressRepositoryProvider)),
);
