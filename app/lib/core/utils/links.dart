import 'package:url_launcher/url_launcher.dart';

/// `sms:` link with the body encoded as %20 (Android SMS apps show "+" for form-encoded spaces).
Uri smsUri(String phone, String body) => Uri.parse('sms:$phone?body=${Uri.encodeComponent(body)}');

Future<void> openSms(String phone, String body) => launchUrl(smsUri(phone, body));
Future<void> callPhone(String phone) => launchUrl(Uri(scheme: 'tel', path: phone));
