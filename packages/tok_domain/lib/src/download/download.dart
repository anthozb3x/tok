enum DownloadFailure {
  network('The download stopped. Check your connection and try again.'),
  damaged('The file received is damaged. Download it again.'),
  disc('I couldn’t write the file. Your disk may be running out of space.'),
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
