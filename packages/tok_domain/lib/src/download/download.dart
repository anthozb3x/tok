enum DownloadFailure {
  network('Le téléchargement s’est arrêté. Vérifie ta connexion et recommence.'),
  damaged('Le fichier reçu est abîmé. Recommence le téléchargement.'),
  disc('Je n’ai pas pu écrire le fichier. Il manque peut-être de la place sur ton disque.'),
  cancelled('');

  const DownloadFailure(this.message);
  final String message;
}

/// A download in progress.
abstract interface class Download {
  /// From 0 to 1.
  Stream<double> get progress;

  /// `null` when everything is ready.
  Future<DownloadFailure?> get end;
  void cancel();
}
