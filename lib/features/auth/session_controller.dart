import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/api/api_client.dart';
import '../profile/profile.dart';

class SessionController extends ChangeNotifier {
  SessionController(this.api);
  final ApiClient api;
  Profile? profile;
  bool loading = true;
  String? startupError;

  Future<void> initialize() async {
    loading = true;
    startupError = null;
    notifyListeners();
    try {
      await api.restore();
      profile = api.hasSession
          ? Profile.fromJson(await api.request('GET', 'profile/me/'))
          : null;
    } on ApiException catch (e) {
      if (e.status == 401 || e.status == 403) {
        await api.clear();
        profile = null;
      } else {
        startupError = e.message;
      }
    } catch (_) {
      startupError = 'Could not restore your session. Please try again.';
    }
    loading = false;
    notifyListeners();
  }

  Future<void> login(String username, String password) async {
    final response = await api.request(
      'POST',
      'auth/login/',
      data: {'username': username, 'password': password},
    );
    await api.saveToken(response['token']);
    await refresh();
  }

  Future<void> register(Map<String, dynamic> data) async {
    final response = await api.request('POST', 'auth/register/', data: data);
    await api.saveToken(response['token']);
    await refresh();
  }

  Future<void> refresh() async {
    profile = Profile.fromJson(await api.request('GET', 'profile/me/'));
    notifyListeners();
  }

  Future<void> logout() async {
    await api.request('POST', 'auth/logout/');
    await api.clear();
    profile = null;
    notifyListeners();
  }

  Future<void> update(Map<String, dynamic> data) async {
    profile = Profile.fromJson(
      await api.request('PATCH', 'profile/me/', data: data),
    );
    notifyListeners();
  }

  Future<void> photo(XFile file) async {
    profile = Profile.fromJson(
      await api.request('POST', 'profile/me/photo/', photo: file),
    );
    notifyListeners();
  }

  Future<Map<String, dynamic>> resolve(double latitude, double longitude) =>
      api.request(
        'POST',
        'locations/resolve/',
        data: {'latitude': latitude, 'longitude': longitude},
      );
  Future<void> location(Map<String, dynamic> data) async {
    profile = Profile.fromJson(
      await api.request('PUT', 'profile/me/location/', data: data),
    );
    notifyListeners();
  }

  Future<void> onboard(
    int step,
    Map<String, dynamic> data, {
    XFile? photo,
  }) async {
    final result = await api.request(
      'POST',
      'profile/me/onboarding/$step/',
      data: data,
      photo: photo,
    );
    profile = Profile.fromJson(
      Map<String, dynamic>.from(result['profile'] as Map),
    );
    notifyListeners();
  }
}
