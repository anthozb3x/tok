import 'dart:async';

import 'package:meta/meta.dart';
import 'package:tok_domain/tok_domain.dart';

/// A piece set on the desk, with its progress.
@immutable
class Desk {
  const Desk(this.open, this.disc);
  final OpenedPiece open;
  final Disc disc;

  Piece get piece => open.piece;
  Desk withDisc(Disc disc) => Desk(open, disc);
}

class OpenPiece {
  const OpenPiece(this._pieces, this._progress);
  final PieceRepository _pieces;
  final ProgressRepository _progress;

  /// `null` if the piece can no longer be read.
  Future<Desk?> call(PieceId id) async {
    final open = await _pieces.open(id);
    if (open == null) return null;
    final disc = await _progress.read(id, passages: open.piece.passages.length);
    await _progress.holdLast(id);
    return Desk(open, disc);
  }
}

class EngraveTake {
  const EngraveTake(this._progress, this._calendar);
  final ProgressRepository _progress;
  final Calendar _calendar;

  /// The screen does not wait for the disk: the answer is immediate, the write follows.
  Engraving call(Desk desk, Take take) {
    final engraving = desk.disc.engrave(take, _calendar.today);
    if (!identical(engraving.disc, desk.disc)) {
      unawaited(_progress.keep(desk.open.id, engraving.disc));
    }
    return engraving;
  }
}

class CountPlayTime {
  const CountPlayTime(this._progress, this._calendar);
  final ProgressRepository _progress;
  final Calendar _calendar;

  Future<void> call(Duration duration) async {
    if (duration > Duration.zero) await _progress.addTime(_calendar.today, duration);
  }
}

/// Adds a file to the repertoire, or replaces a piece with a new version.
class AddPiece {
  const AddPiece(this._pieces, this._progress);
  final PieceRepository _pieces;
  final ProgressRepository _progress;

  Future<PieceCard?> alreadyThere(String file) => _pieces.alreadyThere(file);

  ImportRunning call(String file) => _pieces.add(file);

  /// The progress stays if the notes kept their ids, and starts from zero otherwise.
  Future<ImportRunning> replace(String file, PieceId id) async {
    final before = await _idsOf(id);
    final running = _pieces.add(file, replaced: id);
    return ImportRunning(
      job: running.job,
      result: running.result.then((result) async {
        if (result is! PieceAdded) return result;
        final after = await _idsOf(id);
        final sameNotes = before.length == after.length && before.containsAll(after);
        if (!sameNotes) await _progress.forget(id);
        return result;
      }),
    );
  }

  Future<Set<NoteId>> _idsOf(PieceId id) async => {
    for (final n in (await _pieces.open(id))?.piece.notes ?? const <Note>[]) n.id,
  };
}

class ListRepertoire {
  const ListRepertoire(this._pieces, this._progress);
  final PieceRepository _pieces;
  final ProgressRepository _progress;

  Future<List<Shelving>> call() async => Future.wait([
    for (final card in await _pieces.list())
      _progress.read(card.id, passages: card.passages).then((disc) => Shelving(card, disc)),
  ]);
}

/// Gives a piece another title and composer. An empty title keeps the former one.
class RenamePiece {
  const RenamePiece(this._pieces);
  final PieceRepository _pieces;

  Future<void> call(PieceCard card, {required String title, required String composer}) {
    final written = title.trim();
    return _pieces.rename(
      card.id,
      title: written.isEmpty ? card.title : written,
      composer: composer.trim(),
    );
  }
}

/// Removes a piece and everything engraved on it.
class DeletePiece {
  const DeletePiece(this._pieces, this._progress);
  final PieceRepository _pieces;
  final ProgressRepository _progress;

  Future<void> call(PieceId id) async {
    await _pieces.delete(id);
    await _progress.forget(id);
  }
}
