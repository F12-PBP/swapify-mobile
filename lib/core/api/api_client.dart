import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:image_picker/image_picker.dart';

import 'platform/browser_support_stub.dart'
    if (dart.library.js_interop) 'platform/browser_support_web.dart'
    as platform;

class ApiException implements Exception {
  ApiException(this.status, this.message);
  final int status;
  final String message;
  @override
  String toString() => message;
}

/// Shared token client for native apps and same-origin browser deployments.
class ApiClient {
  ApiClient({
    http.Client? client,
    FlutterSecureStorage? storage,
    String? baseUrl,
  }) : _client = client ?? platform.createClient(),
       _storage = storage ?? const FlutterSecureStorage(),
       _base = Uri.parse(
         baseUrl ??
             const String.fromEnvironment(
               'API_BASE_URL',
               defaultValue: 'https://muh-alfi-swapify.pws.cs.ui.ac.id',
             ),
       );

  final http.Client _client;
  final FlutterSecureStorage _storage;
  final Uri _base;
  final Map<String, String> _cookies = {};
  String? _token;
  bool get hasSession => kIsWeb || (_token?.isNotEmpty ?? false);

  String get _storageKey => 'swapify_token_${_base.host}_${_base.port}';

  Future<void> restore() async {
    if (!kIsWeb) _token = await _storage.read(key: _storageKey);
  }

  Future<void> saveToken(dynamic value) async {
    if (value is! String || value.isEmpty) {
      throw ApiException(
        0,
        'The server did not provide an authentication token.',
      );
    }
    if (!kIsWeb) {
      await _storage.write(key: _storageKey, value: value);
      _token = value;
    }
  }

  Future<void> clear() async {
    _cookies.clear();
    _token = null;
    if (!kIsWeb) await _storage.delete(key: _storageKey);
  }

  Uri _uri(String path) => (kIsWeb ? Uri.base : _base).resolve(
    path.startsWith('chat/rooms/') ? '/$path' : '/api/v1/$path',
  );

  Future<void> _saveCookies(http.Response response) async {
    if (kIsWeb) return;
    final header = response.headers['set-cookie'];
    if (header == null) return;
    for (final part in header.split(RegExp(r',\s*(?=[^;,\s]+=)'))) {
      final pair = part.split(';').first;
      final index = pair.indexOf('=');
      if (index <= 0 || pair.substring(0, index).trim() != 'csrftoken') {
        continue;
      }
      final value = pair.substring(index + 1).trim();
      if (value.isEmpty || part.toLowerCase().contains('max-age=0')) {
        _cookies.remove('csrftoken');
      } else {
        _cookies['csrftoken'] = value;
      }
    }
  }

  Future<Map<String, dynamic>> request(
    String method,
    String path, {
    Map<String, dynamic>? data,
    XFile? photo,
    List<XFile>? photos,
    String photoFieldName = 'new_profile_picture',
    String photosFieldName = 'new_images',
  }) async {
    final body = await _request(
      method,
      path,
      data: data,
      photo: photo,
      photos: photos,
      photoFieldName: photoFieldName,
      photosFieldName: photosFieldName,
    );
    if (body is Map) return Map<String, dynamic>.from(body);
    throw _unexpectedResponse();
  }

  Future<List<dynamic>> requestList(String path) async {
    final body = await _request('GET', path);
    if (body is List) return body;
    if (body is Map && body['results'] is List) {
      return List<dynamic>.from(body['results'] as List);
    }
    throw _unexpectedResponse();
  }

  ApiException _unexpectedResponse() => ApiException(
    0,
    kIsWeb
        ? 'The API returned an unexpected response. Start the Chrome proxy as described in the README.'
        : 'The API returned an unexpected response.',
  );

  Future<dynamic> _request(
    String method,
    String path, {
    Map<String, dynamic>? data,
    XFile? photo,
    List<XFile>? photos,
    String photoFieldName = 'new_profile_picture',
    String photosFieldName = 'new_images',
  }) async {
    if (method != 'GET' &&
        (kIsWeb || _token == null) &&
        (kIsWeb
            ? platform.csrfCookie() == null
            : !_cookies.containsKey('csrftoken'))) {
      await request('GET', 'auth/csrf/');
    }
    final uri = _uri(path);
    final http.BaseRequest req;
    if (photo != null || (photos?.isNotEmpty ?? false)) {
      final multi = http.MultipartRequest(method, uri);
      for (final entry in (data ?? {}).entries) {
        final value = entry.value;
        if (value is Iterable) {
          for (var index = 0; index < value.length; index++) {
            multi.fields['${entry.key}[$index]'] = value
                .elementAt(index)
                .toString();
          }
        } else {
          multi.fields[entry.key] = value.toString();
        }
      }
      Future<void> addPhoto(XFile upload, String fieldName) async {
        final bytes = await upload.readAsBytes();
        final ext = upload.name.toLowerCase().split('.').last;
        final type = switch (ext) {
          'jpg' || 'jpeg' => 'jpeg',
          'png' => 'png',
          'webp' => 'webp',
          _ => '',
        };
        if (type.isEmpty || bytes.length > 5 * 1024 * 1024) {
          throw ApiException(0, 'Choose a JPG, PNG, or WebP image up to 5 MB.');
        }
        multi.files.add(
          http.MultipartFile.fromBytes(
            fieldName,
            bytes,
            filename: upload.name,
            contentType: MediaType('image', type),
          ),
        );
      }

      if (photo != null) await addPhoto(photo, photoFieldName);
      for (final upload in photos ?? const <XFile>[]) {
        await addPhoto(upload, photosFieldName);
      }
      req = multi;
    } else {
      final plain = http.Request(method, uri);
      if (data != null) {
        plain.headers['Content-Type'] = 'application/json';
        plain.body = jsonEncode(data);
      }
      req = plain;
    }
    req.headers['Accept'] = 'application/json';
    if (!kIsWeb && _token != null) {
      req.headers['Authorization'] = 'Token $_token';
    }
    if (!kIsWeb && _token == null && _cookies.isNotEmpty) {
      req.headers['Cookie'] = _cookies.entries
          .map((e) => '${e.key}=${e.value}')
          .join('; ');
    }
    if (!kIsWeb && method != 'GET' && uri.scheme == 'https') {
      req.headers['Referer'] = _base.origin;
    }
    final csrfToken = kIsWeb ? platform.csrfCookie() : _cookies['csrftoken'];
    if (method != 'GET' && csrfToken != null) {
      req.headers['X-CSRFToken'] = csrfToken;
    }
    try {
      final response = await http.Response.fromStream(await _client.send(req));
      await _saveCookies(response);
      dynamic body;
      try {
        body = jsonDecode(utf8.decode(response.bodyBytes));
      } catch (_) {
        body = null;
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ApiException(
          response.statusCode,
          _errorMessage(body, response.statusCode),
        );
      }
      if (response.statusCode == 204 || response.bodyBytes.isEmpty) {
        return <String, dynamic>{};
      }
      if (body is! Map && body is! List) throw _unexpectedResponse();
      return body;
    } on SocketException catch (error) {
      if (kDebugMode) {
        debugPrint('API connection failed: ${error.osError ?? error.message}');
      }
      throw ApiException(
        0,
        'Could not connect. Check your connection and try again.',
      );
    } on http.ClientException catch (error) {
      if (kDebugMode) {
        debugPrint('API client failed: ${error.message}');
      }
      throw ApiException(
        0,
        'Could not connect. Check your connection and try again.',
      );
    }
  }

  String _errorMessage(dynamic body, int status) {
    if (body is Map) {
      return body.entries
          .map((e) {
            final value = e.value is List
                ? (e.value as List).join(' ')
                : e.value.toString();
            return e.key == 'detail' ||
                    e.key == '__all__' ||
                    e.key == 'non_field_errors'
                ? value
                : '${e.key.toString().replaceAll('_', ' ')}: $value';
          })
          .join('\n');
    }
    return 'Request failed ($status). Please try again.';
  }
}
