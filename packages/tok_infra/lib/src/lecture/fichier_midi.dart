/// Un événement qui compte pour Tok, à une heure donnée en « ticks ».
sealed class EvenementMidi {
  const EvenementMidi(this.tick);
  final int tick;
}

class NoteMidi extends EvenementMidi {
  const NoteMidi(super.tick, this.midi, this.enfoncee);
  final int midi;
  final bool enfoncee;
}

class PedaleMidi extends EvenementMidi {
  const PedaleMidi(super.tick, this.enfoncee);
  final bool enfoncee;
}

class TempoMidi extends EvenementMidi {
  const TempoMidi(super.tick, this.microsecondesParNoire);
  final int microsecondesParNoire;
}

class ChiffrageMidi extends EvenementMidi {
  const ChiffrageMidi(super.tick, this.temps, this.unite);
  final int temps;
  final int unite;
}

class TitreMidi extends EvenementMidi {
  const TitreMidi(super.tick, this.texte);
  final String texte;
}

/// Un fichier MIDI standard, réduit à ses événements utiles.
class FichierMidi {
  FichierMidi._(this.ticksParNoire, this.pistes);

  factory FichierMidi.lire(List<int> octets) {
    final flux = _Flux(octets);
    if (flux.texte(4) != 'MThd') throw const FormatException('en-tête MIDI absent');
    final tailleEntete = flux.entier(4);
    flux.entier(2);
    flux.entier(2);
    final division = flux.entier(2);
    if (division == 0 || division & 0x8000 != 0) {
      throw const FormatException('temps en images par seconde');
    }
    flux.avancer(tailleEntete - 6);
    final pistes = <List<EvenementMidi>>[];
    while (flux.reste >= 8) {
      final type = flux.texte(4);
      final bloc = flux.bloc(flux.entier(4));
      if (type == 'MTrk') pistes.add(_lirePiste(bloc));
    }
    return FichierMidi._(division, pistes);
  }

  final int ticksParNoire;
  final List<List<EvenementMidi>> pistes;

  /// Le canal 10, compté à partir de 0 : la batterie.
  static const _batterie = 9;

  static List<EvenementMidi> _lirePiste(_Flux flux) {
    final evenements = <EvenementMidi>[];
    var tick = 0;
    var statut = 0;
    while (flux.reste > 0) {
      tick += flux.variable();
      if (flux.voir >= 0x80) statut = flux.octet();
      if (statut == 0xFF) {
        final type = flux.octet();
        final donnees = flux.bloc(flux.variable());
        if (type == 0x2F) break;
        final meta = _meta(tick, type, donnees);
        if (meta != null) evenements.add(meta);
      } else if (statut >= 0xF0) {
        flux.avancer(flux.variable());
      } else if (statut >= 0x80) {
        final a = flux.octet();
        final commande = statut & 0xF0;
        final b = commande == 0xC0 || commande == 0xD0 ? 0 : flux.octet();
        if (statut & 0x0F == _batterie) continue;
        if (commande == 0x90 || commande == 0x80) {
          evenements.add(NoteMidi(tick, a, commande == 0x90 && b > 0));
        } else if (commande == 0xB0 && a == 64) {
          evenements.add(PedaleMidi(tick, b >= 64));
        }
      } else {
        throw const FormatException('événement MIDI sans statut');
      }
    }
    return evenements;
  }

  static EvenementMidi? _meta(int tick, int type, _Flux donnees) => switch (type) {
    0x03 => TitreMidi(tick, donnees.texte(donnees.reste).trim()),
    0x51 when donnees.reste == 3 => TempoMidi(tick, donnees.entier(3)),
    0x58 when donnees.reste >= 2 => ChiffrageMidi(tick, donnees.octet(), 1 << donnees.octet()),
    _ => null,
  };
}

class _Flux {
  _Flux(this._octets);

  final List<int> _octets;
  int _i = 0;

  int get reste => _octets.length - _i;
  int get voir => _octets[_i];
  int octet() => _octets[_i++];
  void avancer(int n) => _i += n;

  int entier(int taille) {
    var v = 0;
    for (var i = 0; i < taille; i++) {
      v = v << 8 | octet();
    }
    return v;
  }

  int variable() {
    var v = 0;
    int o;
    do {
      o = octet();
      v = v << 7 | o & 0x7F;
    } while (o >= 0x80);
    return v;
  }

  _Flux bloc(int taille) {
    final fin = _i + taille;
    if (taille < 0 || fin > _octets.length) throw const FormatException('fichier MIDI coupé');
    final b = _Flux(_octets.sublist(_i, fin));
    _i = fin;
    return b;
  }

  String texte(int taille) => String.fromCharCodes(bloc(taille)._octets);
}
