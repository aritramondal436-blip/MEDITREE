import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

class ApiService {
  ApiService._();

  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://meditree-lceo.onrender.com',
  );
  static const Duration timeout = Duration(seconds: 20);

  static Future<Map<String, String>> _authHeaders() async {
    final user = FirebaseAuth.instance.currentUser;
    final token = await user?.getIdToken();
    if (token == null || token.isEmpty) {
      throw const ApiException('You are not logged in. Please sign in again.',
          statusCode: 401);
    }
    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  static Future<dynamic> _send(
    String method,
    String path, {
    Map<String, dynamic>? body,
  }) async {
    final uri = Uri.parse('$baseUrl$path');
    final request = http.Request(method, uri)
      ..headers.addAll(await _authHeaders());
    if (body != null) {
      request.body = jsonEncode(body);
    }

    http.Response response;
    try {
      final streamed = await request.send().timeout(timeout);
      response = await http.Response.fromStream(streamed).timeout(timeout);
    } on TimeoutException {
      throw const ApiException('The server took too long to respond.');
    } catch (error) {
      throw const ApiException(
        'Cannot reach the server. Check your connection and try again.',
      );
    }

    dynamic data;
    try {
      data = response.body.isNotEmpty ? jsonDecode(response.body) : null;
    } catch (_) {
      data = null;
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return data;
    }

    String message = 'Request failed (${response.statusCode})';
    if (data is Map<String, dynamic>) {
      final detail = data['detail'];
      if (detail is String && detail.isNotEmpty) {
        message = detail;
      } else if (detail is List && detail.isNotEmpty) {
        final first = detail.first;
        if (first is Map && first['msg'] is String) {
          message = 'Invalid request: ${first['msg']}';
        }
      }
    }
    throw ApiException(message, statusCode: response.statusCode);
  }

  static Future<Map<String, dynamic>> _getMap(String path) async {
    final data = await _send('GET', path);
    if (data is Map<String, dynamic>) return data;
    throw const ApiException('Unexpected response from server.');
  }

  static Future<List<Map<String, dynamic>>> _getList(String path) async {
    final data = await _send('GET', path);
    if (data is List) {
      return data
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    throw const ApiException('Unexpected response from server.');
  }

  static Future<Map<String, dynamic>> _post(
    String path,
    Map<String, dynamic> body,
  ) async {
    final data = await _send('POST', path, body: body);
    if (data is Map<String, dynamic>) return data;
    throw const ApiException('Unexpected response from server.');
  }

  static Future<Map<String, dynamic>> _put(
    String path,
    Map<String, dynamic> body,
  ) async {
    final data = await _send('PUT', path, body: body);
    if (data is Map<String, dynamic>) return data;
    throw const ApiException('Unexpected response from server.');
  }

  static Future<Map<String, dynamic>> _patch(String path) async {
    final data = await _send('PATCH', path);
    if (data is Map<String, dynamic>) return data;
    throw const ApiException('Unexpected response from server.');
  }

  static Future<Map<String, dynamic>> getProfile() => _getMap('/profile');

  static Future<Map<String, dynamic>> updateProfile(
    Map<String, dynamic> body,
  ) =>
      _put('/profile', body);

  static Future<Map<String, dynamic>> placeAppointment(
    Map<String, dynamic> body,
  ) =>
      _post('/appointments', body);

  static Future<List<Map<String, dynamic>>> getAppointments() =>
      _getList('/appointments');

  static Future<Map<String, dynamic>> cancelAppointment(String id) =>
      _patch('/appointments/$id/cancel');

  static Future<Map<String, dynamic>> placeAmbulanceRequest(
    Map<String, dynamic> body,
  ) =>
      _post('/ambulance-requests', body);

  static Future<List<Map<String, dynamic>>> getAmbulanceRequests() =>
      _getList('/ambulance-requests');

  static Future<Map<String, dynamic>> cancelAmbulanceRequest(String id) =>
      _patch('/ambulance-requests/$id/cancel');

  static Future<Map<String, dynamic>> placeMedicineOrder(
    Map<String, dynamic> body,
  ) =>
      _post('/medicine-orders', body);

  static Future<List<Map<String, dynamic>>> getMedicineOrders() =>
      _getList('/medicine-orders');

  static Future<Map<String, dynamic>> cancelMedicineOrder(String id) =>
      _patch('/medicine-orders/$id/cancel');

  static Future<List<Map<String, dynamic>>> getReports() =>
      _getList('/reports');

  static Future<List<Map<String, dynamic>>> getNotifications() =>
      _getList('/notifications');

  static Future<Map<String, dynamic>> markNotificationRead(String id) =>
      _patch('/notifications/$id/read');

  static Future<void> markAllNotificationsRead(
    List<Map<String, dynamic>> notifications,
  ) async {
    for (final notification in notifications) {
      if (notification['read'] == true) continue;
      final id = notification['id'];
      if (id == null) continue;
      await markNotificationRead(id.toString());
    }
  }
}
