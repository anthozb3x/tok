import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:tok_domain/tok_domain.dart';

/// Reçoit un fichier, vérifie son empreinte, puis le confie à [poser].
/// Rien ne reste si ça rate.
class VerifiedDownload implements Download {
  VerifiedDownload({
    required this._client,
    required this._address,
    required this._size,
    required this._checksum,
    required this._partial,
    required this._lay,
  }) {
    end = _execute();
  }

  final HttpClient _client;
  final String _address;
  final int _size;
  final String _checksum;
  final File _partial;
  final Future<void> Function(File received) _lay;
  final _progress = StreamController<double>.broadcast();
  bool _cancelled = false;

  @override
  Stream<double> get progress => _progress.stream;
  @override
  late final Future<DownloadFailure?> end;
  @override
  void cancel() => _cancelled = true;

  Future<DownloadFailure?> _execute() async {
    try {
      await _partial.parent.create(recursive: true);
      final failure = await _receive();
      if (failure != null) return failure;
      final checksum = await sha256.bind(_partial.openRead()).first;
      if ('$checksum' != _checksum) return DownloadFailure.damaged;
      if (_cancelled) return DownloadFailure.cancelled;
      await _lay(_partial);
      return null;
    } on SocketException {
      return DownloadFailure.network;
    } on HttpException {
      return DownloadFailure.network;
    } on TlsException {
      return DownloadFailure.network;
    } on TimeoutException {
      return DownloadFailure.network;
    } on FileSystemException {
      return DownloadFailure.disc;
    } on Exception {
      return DownloadFailure.damaged;
    } finally {
      if (_partial.existsSync()) _partial.deleteSync();
      await _progress.close();
    }
  }

  Future<DownloadFailure?> _receive() async {
    final request = await _client.getUrl(Uri.parse(_address));
    final response = await request.close().timeout(const Duration(seconds: 30));
    if (response.statusCode != HttpStatus.ok) return DownloadFailure.network;
    final total = _size > 0 ? _size : response.contentLength;
    final output = _partial.openWrite();
    var received = 0;
    try {
      await for (final block in response.timeout(const Duration(seconds: 60))) {
        if (_cancelled) return DownloadFailure.cancelled;
        output.add(block);
        received += block.length;
        // Sans cette attente, un disque lent remplirait la mémoire.
        if (received % (1 << 22) < block.length) await output.flush();
        if (total > 0) _progress.add((received / total).clamp(0, 1).toDouble());
      }
    } finally {
      await output.close();
    }
    return null;
  }
}
