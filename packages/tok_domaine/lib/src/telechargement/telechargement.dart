enum EchecTelechargement {
  reseau('Le téléchargement s’est arrêté. Vérifie ta connexion et recommence.'),
  abime('Le fichier reçu est abîmé. Recommence le téléchargement.'),
  disque('Je n’ai pas pu écrire le fichier. Il manque peut-être de la place sur ton disque.'),
  annule('');

  const EchecTelechargement(this.message);
  final String message;
}

/// Un téléchargement en cours.
abstract interface class Telechargement {
  /// De 0 à 1.
  Stream<double> get avancee;

  /// `null` quand tout est prêt.
  Future<EchecTelechargement?> get fin;
  void annuler();
}
