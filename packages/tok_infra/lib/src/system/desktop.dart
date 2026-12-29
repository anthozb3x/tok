import 'package:file_selector/file_selector.dart';
import 'package:tok_domain/tok_domain.dart';
import 'package:url_launcher/url_launcher.dart';

class SystemPicker implements FilesPicker {
  const SystemPicker();

  @override
  Future<String?> choose({required String what, required List<String> extensions}) async {
    final file = await openFile(
      acceptedTypeGroups: [XTypeGroup(label: what, extensions: extensions)],
    );
    return file?.path;
  }
}

class SystemOpener implements Opener {
  const SystemOpener();

  @override
  Future<void> folder(String path) => launchUrl(Uri.directory(path));

  @override
  Future<void> address(String url) => launchUrl(Uri.parse(url));
}
