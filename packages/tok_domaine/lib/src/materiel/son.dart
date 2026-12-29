import '../jeu/valeurs_jeu.dart';
import '../partition/valeurs.dart';

/// Une note qui sonne.
extension type const Voix(int id) {}

enum EtatSon {
  pret(''),
  sansSortie('Je ne trouve pas de sortie audio. Tu peux jouer, mais sans son.'),
  sansBanque('Les sons du piano sont introuvables. Réinstalle l’app pour les retrouver.');

  const EtatSon(this.message);

  /// Une phrase pour l'utilisateur, vide si tout va bien.
  final String message;
}

/// La carte son. Sans elle, l'app marche en silence : aucune méthode ne lève d'exception.
abstract interface class SortieSon {
  /// Charge tout en mémoire : plus rien n'est lu sur le disque ensuite.
  Future<EtatSon> preparer();

  /// `null` si aucun son n'est possible.
  Voix? jouer(Hauteur hauteur, Force force);
  void relacher(Voix voix);

  /// Un clic de métronome.
  void battre({required bool premier});

  /// De 0 à 1.
  void regler(double volume);

  /// Le temps que la carte son garde en réserve avant de jouer.
  Duration get tampon;

  List<String> get sorties;
  Future<void> choisirSortie(String? nom);
  Future<void> fermer();
}

/// Fait sonner ce que jouent l'utilisateur et Tok, avec la pédale.
class Instrument {
  Instrument(this._son);

  final SortieSon _son;

  /// Faux avec « Mon piano » : le clavier de l'utilisateur a déjà son propre son.
  bool sonDuJoueur = true;

  final _joueur = <Hauteur, Voix>{};
  final _tenues = <Voix>[];
  final _tok = <Hauteur, Voix>{};
  bool _pedale = false;

  void enfoncer(Hauteur hauteur, Force force) {
    if (!sonDuJoueur) return;
    _relacher(_joueur.remove(hauteur));
    final voix = _son.jouer(hauteur, force);
    if (voix != null) _joueur[hauteur] = voix;
  }

  /// Avec la pédale, la note continue de sonner.
  void relacher(Hauteur hauteur) {
    final voix = _joueur.remove(hauteur);
    if (voix != null && _pedale) {
      _tenues.add(voix);
    } else {
      _relacher(voix);
    }
  }

  void pedale({required bool enfoncee}) {
    _pedale = enfoncee;
    if (enfoncee) return;
    _tenues.forEach(_son.relacher);
    _tenues.clear();
  }

  void tokJoue(Hauteur hauteur, Force force) {
    _relacher(_tok.remove(hauteur));
    final voix = _son.jouer(hauteur, force);
    if (voix != null) _tok[hauteur] = voix;
  }

  void tokRelache(Hauteur hauteur) => _relacher(_tok.remove(hauteur));

  void battre({required bool premier}) => _son.battre(premier: premier);

  void _relacher(Voix? voix) {
    if (voix != null) _son.relacher(voix);
  }
}
