import 'package:url_launcher/url_launcher.dart';

import '../../application/ports/url_launcher_port.dart';

class SystemUrlLauncher implements UrlLauncherPort {
  const SystemUrlLauncher();

  @override
  Future<bool> open(Uri uri) =>
      launchUrl(uri, mode: LaunchMode.externalApplication);
}
