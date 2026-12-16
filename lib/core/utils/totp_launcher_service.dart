import 'package:url_launcher/url_launcher.dart';
import '../../app/config/app_config.dart';

class TotpLauncherService {
  const TotpLauncherService();

  Future<bool> launchAuthenticatorIfMobile(String provisioningUri) async {
    if (!AppConfig.isAndroid || provisioningUri.isEmpty) return false;
    final uri = Uri.tryParse(provisioningUri);
    if (uri == null) return false;
    final canOpen = await canLaunchUrl(uri);
    if (!canOpen) return false;
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}