import 'package:tok_domain/tok_domain.dart';

/// The names written in the user's files and spoken by the atelier. They are a file format:
/// renaming a Dart value must never change them.
const savedHand = {Hand.right: 'droite', Hand.left: 'gauche'};

const savedPlayedHands = {
  PlayedHands.right: 'droite',
  PlayedHands.left: 'gauche',
  PlayedHands.both: 'lesDeux',
};

const savedNoteNames = {
  NoteNames.french: 'francais',
  NoteNames.english: 'anglais',
  NoteNames.none: 'aucun',
};

const savedLanguage = {Language.french: 'fr', Language.english: 'en'};

const savedDoubtKind = {
  DoubtKind.rhythm: 'rythme',
  DoubtKind.accidental: 'alteration',
  DoubtKind.reported: 'signale',
};

const savedDoubtStatus = {
  DoubtStatus.toVerify: 'a_verifier',
  DoubtStatus.confirmed: 'validee',
  DoubtStatus.corrected: 'corrigee',
};

const savedFailureReason = {
  FailureReason.unreadable: 'illisible',
  FailureReason.empty: 'vide',
  FailureReason.noNote: 'sansNote',
  FailureReason.unknownFormat: 'formatInconnu',
  FailureReason.alreadyExists: 'existeDeja',
  FailureReason.cancelled: 'annule',
  FailureReason.atelierMissing: 'atelierAbsent',
  FailureReason.unreadablePhoto: 'photoIllisible',
  FailureReason.photoModuleMissing: 'modulePhotoAbsent',
  FailureReason.drawing: 'dessin',
};

extension SavedNames<T extends Enum> on Map<T, String> {
  /// The value saved under [name], or `null` for a name this version does not know.
  T? read(Object? name) {
    for (final MapEntry(:key, :value) in entries) {
      if (value == name) return key;
    }
    return null;
  }
}
