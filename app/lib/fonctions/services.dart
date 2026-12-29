import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tok_application/tok_application.dart';
import 'package:tok_domaine/tok_domaine.dart';

/// Ce dont les ViewModels ont besoin. `composition/` donne les vraies implémentations,
/// les tests donnent des fausses.
Never _aFournir(Ref _) => throw UnimplementedError('service non fourni');

final horlogeProvider = Provider<Horloge>(_aFournir);
final calendrierProvider = Provider<Calendrier>(_aFournir);
final sourceNotesProvider = Provider<SourceNotes>(_aFournir);
final priseMidiProvider = Provider<PriseMidi>(_aFournir);
final sortieSonProvider = Provider<SortieSon>(_aFournir);
final depotReglagesProvider = Provider<DepotReglages>(_aFournir);
final reglagesDeDepartProvider = Provider<Reglages>((_) => const Reglages());
final depotMorceauxProvider = Provider<DepotMorceaux>(_aFournir);
final depotProgressionProvider = Provider<DepotProgression>(_aFournir);

final clavierDuPcProvider = Provider<SourceCoupable>(_aFournir);

/// Le chargement du piano, commencé au lancement.
final preparationDuSonProvider = FutureProvider<EtatSon>(_aFournir);

final appliquerReglagesProvider = Provider(
  (ref) => AppliquerReglages(
    ref.watch(instrumentProvider),
    ref.watch(sortieSonProvider),
    ref.watch(clavierDuPcProvider),
  ),
);
final instrumentProvider = Provider((ref) => Instrument(ref.watch(sortieSonProvider)));
final faireSonnerProvider = Provider((ref) => FaireSonner(ref.watch(instrumentProvider)));
final preparerSeanceProvider = Provider((ref) => PreparerSeance(ref.watch(horlogeProvider)));
final ouvrirMorceauProvider = Provider(
  (ref) => OuvrirMorceau(ref.watch(depotMorceauxProvider), ref.watch(depotProgressionProvider)),
);
final graverPriseProvider = Provider(
  (ref) => GraverPrise(ref.watch(depotProgressionProvider), ref.watch(calendrierProvider)),
);
final compterLeJeuProvider = Provider(
  (ref) => CompterLeJeu(ref.watch(depotProgressionProvider), ref.watch(calendrierProvider)),
);

final selecteurProvider = Provider<SelecteurDeFichiers>(_aFournir);
final ouvreurProvider = Provider<Ouvreur>(_aFournir);

/// `null` là où Tok ne sait pas se mettre à jour.
final miseAJourProvider = Provider<MiseAJour?>(_aFournir);
final modulePhotoProvider = Provider<ModulePhoto>(_aFournir);
final examinateurProvider = Provider<ExaminateurDePhotos>(_aFournir);

final ajouterMorceauProvider = Provider(
  (ref) => AjouterMorceau(ref.watch(depotMorceauxProvider), ref.watch(depotProgressionProvider)),
);
final corrigerMesureProvider = Provider(
  (ref) => CorrigerMesure(ref.watch(depotMorceauxProvider), ref.watch(depotProgressionProvider)),
);
final listerRepertoireProvider = Provider(
  (ref) => ListerRepertoire(ref.watch(depotMorceauxProvider), ref.watch(depotProgressionProvider)),
);
final supprimerMorceauProvider = Provider(
  (ref) => SupprimerMorceau(ref.watch(depotMorceauxProvider), ref.watch(depotProgressionProvider)),
);
