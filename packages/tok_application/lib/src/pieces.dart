import 'package:meta/meta.dart';
import 'package:tok_domain/tok_domain.dart';

/// Un morceau posé sur le pupitre, avec sa progression.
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

  /// `null` si le morceau ne se lit plus.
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

  Future<Engraving> call(Desk desk, Take take) async {
    final engraving = desk.disc.engrave(take, _calendar.today);
    if (engraving.best == null) await _progress.keep(desk.open.id, engraving.disc);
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

/// Ajoute un fichier au répertoire, ou remplace un morceau par une nouvelle version.
class AddPiece {
  const AddPiece(this._pieces, this._progress);
  final PieceRepository _pieces;
  final ProgressRepository _progress;

  Future<PieceCard?> alreadyThere(String file) => _pieces.alreadyThere(file);

  ImportRunning call(String file) => _pieces.add(file);

  /// La progression reste si les notes ont gardé leurs `id`, et repart de zéro sinon.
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

/// Enlève un morceau et tout ce qui a été gravé dessus.
class DeletePiece {
  const DeletePiece(this._pieces, this._progress);
  final PieceRepository _pieces;
  final ProgressRepository _progress;

  Future<void> call(PieceId id) async {
    await _pieces.delete(id);
    await _progress.forget(id);
  }
}
