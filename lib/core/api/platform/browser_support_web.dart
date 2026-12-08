import 'package:http/browser_client.dart';
import 'package:http/http.dart' as http;
import 'package:web/web.dart' as web;

http.Client createClient() => BrowserClient()..withCredentials = true;
String? csrfCookie() {
  final cookies = web.document.cookie.split(';');
  for (final cookie in cookies) {
    final value = cookie.trim();
    if (value.startsWith('csrftoken=')) {
      return Uri.decodeComponent(value.substring('csrftoken='.length));
    }
  }
  return null;
}
