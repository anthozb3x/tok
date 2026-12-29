import 'package:meta/meta.dart';

import '../jeu/evenements.dart';
import '../jeu/valeurs_jeu.dart';
import '../partition/morceau.dart';
import '../partition/valeurs.dart';
import '../repertoire/repertoire.dart';

/// Une prise gardée sur le disque, avec sa date.
@immutable
class Sillon {
  const Sillon(this.prise, this.date);
  final Prise prise;
  final DateTime date;
}

/// La progression d'un morceau : un emplacement par passage.
@immutable
class Disque {
  Disque(this.passages, [Map<int, Sillon> sillons = const {}])
    : sillons = Map.unmodifiable({
        for (final MapEntry(:key, :value) in sillons.entries)
          if (key >= 1 && key <= passages) key: value,
      });

  final int passages;

  /// Par numéro de passage.
  final Map<int, Sillon> sillons;

  int get graves => sillons.length;
  bool get complet => passages > 0 && graves == passages;
  Prise? prise(int passage) => sillons[passage]?.prise;

  /// La force de chaque note jouée dans la prise d'un passage, pour la réentendre.
  Map<IdNote, Force> forces(Morceau morceau, int passage) {
    final prise = this.prise(passage);
    if (prise == null) return const {};
    final notes = [
      for (final n in morceau.notesDe(morceau.passages[passage - 1]))
        if (!n.petite && prise.mains.comprend(n.main)) n,
    ];
    // Le morceau a changé depuis : on ne sait plus à qui sont les forces.
    if (notes.length != prise.intensites.length) return const {};
    return {
      for (final (i, n) in notes.indexed)
        if (prise.intensites[i].valeur > 0) n.id: prise.intensites[i],
    };
  }

  Score? get meilleurScore => sillons.isEmpty
      ? null
      : sillons.values.map((s) => s.prise.score).reduce((a, b) => a.valeur >= b.valeur ? a : b);

  /// Le premier passage à graver, ou le premier de tous si le disque est complet.
  int get prochain {
    for (var p = 1; p <= passages; p++) {
      if (!sillons.containsKey(p)) return p;
    }
    return 1;
  }

  /// Garde [prise] si elle égale ou dépasse l'ancienne.
  Gravure graver(Prise prise, DateTime date) {
    if (!prise.score.grave) throw ArgumentError.value(prise.score, 'score');
    final ancienne = this.prise(prise.passage);
    if (ancienne != null && ancienne.score.valeur > prise.score.valeur) {
      return Gravure(this, meilleure: ancienne);
    }
    return Gravure(Disque(passages, {...sillons, prise.passage: Sillon(prise, date)}));
  }

  /// Le même disque après une correction ou un nouvel import.
  Disque avecPassages(int nombre, {Set<int> effaces = const {}}) => Disque(nombre, {
    for (final MapEntry(:key, :value) in sillons.entries)
      if (!effaces.contains(key)) key: value,
  });
}

/// Ce que donne une nouvelle prise.
@immutable
class Gravure {
  const Gravure(this.disque, {this.meilleure});
  final Disque disque;

  /// L'ancienne prise, restée parce qu'elle était meilleure.
  final Prise? meilleure;
}

/// Un morceau du répertoire, avec ce qui en est gravé.
@immutable
class Rangement {
  const Rangement(this.fiche, this.disque);
  final FicheMorceau fiche;
  final Disque disque;
}

/// Le temps passé à jouer, jour par jour.
@immutable
class TempsDeJeu {
  const TempsDeJeu([this.jours = const {}]);

  /// Par jour, à minuit.
  final Map<DateTime, Duration> jours;

  static DateTime jour(DateTime d) => DateTime(d.year, d.month, d.day);

  TempsDeJeu ajouter(DateTime date, Duration duree) =>
      TempsDeJeu({...jours, jour(date): (jours[jour(date)] ?? Duration.zero) + duree});

  /// Les sept derniers jours, le plus ancien d'abord.
  List<(DateTime, Duration)> semaine(DateTime aujourdhui) => [
    for (var i = 6; i >= 0; i--)
      if (DateTime(aujourdhui.year, aujourdhui.month, aujourdhui.day - i) case final j)
        (j, jours[j] ?? Duration.zero),
  ];
}

/// Compte le temps vraiment joué : au-delà de [patience] sans rien, on est parti.
class CompteurDeJeu {
  CompteurDeJeu(this._horloge);

  static const patience = Duration(seconds: 30);

  final Horloge _horloge;
  Duration? _dernier;
  Duration _total = Duration.zero;

  /// Quelque chose vient de se passer : une note, un pas, un battement.
  void signe() {
    final maintenant = _horloge.maintenant;
    final depuis = maintenant - (_dernier ?? maintenant);
    _total += depuis > patience ? patience : depuis;
    _dernier = maintenant;
  }

  /// Rend le temps compté et repart de zéro.
  Duration arreter() {
    if (_dernier != null) signe();
    final total = _total;
    _dernier = null;
    _total = Duration.zero;
    return total;
  }
}

/// La date du jour, donnée de l'extérieur.
abstract interface class Calendrier {
  DateTime get aujourdhui;
}

/// Garde les disques et le temps de jeu.
abstract interface class DepotProgression {
  Future<Disque> lire(IdMorceau id, {required int passages});
  Future<void> garder(IdMorceau id, Disque disque);
  Future<void> oublier(IdMorceau id);
  Future<TempsDeJeu> temps();
  Future<void> ajouterTemps(DateTime date, Duration duree);
  Future<IdMorceau?> dernierMorceau();
  Future<void> retenirDernier(IdMorceau id);

  /// Les fichiers illisibles mis de côté depuis le lancement.
  List<String> get abimes;
}
