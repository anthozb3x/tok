enum DownloadFailure {
  network('Le téléchargement s’est arrêté. Vérifie ta connexion et recommence.'),
  damaged('Le fichier reçu est abîmé. Recommence le téléchargement.'),
  disc('Je n’ai pas pu écrire le fichier. Il manque peut-être de la place sur ton disque.'),
  cancelled('');

  const DownloadFailure(this.message);
  final String message;
}

/// Un téléchargement en cours.
abstract interface class Download {
  /// De 0 à 1.
  Stream<double> get progress;

  /// `null` quand tout est prêt.
  Future<DownloadFailure?> get end;
  void cancel();
}
