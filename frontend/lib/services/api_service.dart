import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

class ApiService {
  ApiService._();

  static const String baseUrl = 'https://meditree-lceo.onrender.com';

  static Future<Map<String, String>> _authHeaders() async {
    final user = FirebaseAuth.instance.currentUser;
    final token = await user?.getIdToken();
    if (token == null || token.isEmpty) {
      throw Exception('You are not logged in. Please sign in again.');
    }
    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  static dynamic _decodeResponse(http.Response response) {
    final body = response.body.isNotEmpty ? jsonDecode(response.body) : null;
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return body;
    }
    String message = 'Request failed (${response.statusCode})';
    if (body is Map<String, dynamic>) {
      final detail = body['detail'];
      if (detail is String && detail.isNotEmpty) {
        message = detail;
      } else if (detail != null) {
        message = detail.toString();
      }
    }
    throw Exception(message);
  }

  static Future<Map<String, dynamic>> _post(
    String path,
    Map<String, dynamic> payload,
  ) async {
    final response = await http.post(
      Uri.parse('$baseUrl$path'),
      headers: await _authHeaders(),
      body: jsonEncode(payload),
    );
    final data = _decodeResponse(response);
    if (data is Map<String, dynamic>) return data;
    throw Exception('Unexpected response from server.');
  }

  static Future<List<Map<String, dynamic>>> _getList(String path) async {
    final response = await http.get(
      Uri.parse('$baseUrl$path'),
      headers: await _authHeaders(),
    );
    final data = _decodeResponse(response);
    if (data is List) {
      return data
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    throw Exception('Unexpected response from server.');
  }

  static Future<Map<String, dynamic>> _getMap(String path) async {
    final response = await http.get(
      Uri.parse('$baseUrl$path'),
      headers: await _authHeaders(),
    );
    final data = _decodeResponse(response);
    if (data is Map<String, dynamic>) return data;
    throw Exception('Unexpected response from server.');
  }

  static Future<Map<String, dynamic>> _patch(
    String path, [
    Map<String, dynamic>? payload,
  ]) async {
    final response = await http.patch(
      Uri.parse('$baseUrl$path'),
      headers: await _authHeaders(),
      body: payload == null ? null : jsonEncode(payload),
    );
    final data = _decodeResponse(response);
    if (data is Map<String, dynamic>) return data;
    throw Exception('Unexpected response from server.');
  }

  static Future<Map<String, dynamic>> placeMedicineOrder(
    Map<String, dynamic> body,
  ) {
    return _post('/medicine-orders', body);
  }

  static Future<List<Map<String, dynamic>>> getMedicineOrders() {
    return _getList('/medicine-orders');
  }

  static Future<Map<String, dynamic>> placeAppointment(
    Map<String, dynamic> body,
  ) {
    return _post('/appointments', body);
  }

  static Future<List<Map<String, dynamic>>> getAppointments() {
    return _getList('/appointments');
  }

  static Future<Map<String, dynamic>> placeAmbulanceRequest(
    Map<String, dynamic> body,
  ) {
    return _post('/ambulance-requests', body);
  }

  static Future<List<Map<String, dynamic>>> getAmbulanceRequests() {
    return _getList('/ambulance-requests');
  }

  static Future<Map<String, dynamic>> getProfile() {
    return _getMap('/profile');
  }

  static Future<Map<String, dynamic>> updateProfile(
    Map<String, dynamic> body,
  ) async {
    final response = await http.put(
      Uri.parse('$baseUrl/profile'),
      headers: await _authHeaders(),
      body: jsonEncode(body),
    );
    final data = _decodeResponse(response);
    if (data is Map<String, dynamic>) return data;
    throw Exception('Unexpected response from server.');
  }

  static Future<List<Map<String, dynamic>>> getReports() {
    return _getList('/reports');
  }

  static Future<List<Map<String, dynamic>>> getNotifications() {
    return _getList('/notifications');
  }

  static Future<Map<String, dynamic>> markNotificationRead(String id) {
    return _patch('/notifications/$id/read');
  }

  static Future<Map<String, dynamic>> cancelAppointment(String id) {
    return _patch('/appointments/$id/cancel');
  }

  static Future<Map<String, dynamic>> cancelAmbulanceRequest(String id) {
    return _patch('/ambulance-requests/$id/cancel');
  }

  static Future<Map<String, dynamic>> cancelMedicineOrder(String id) {
    return _patch('/medicine-orders/$id/cancel');
  }
}
