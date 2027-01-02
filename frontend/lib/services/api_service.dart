import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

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
  static const Duration timeout = Duration(seconds: 60);
  static const int _maxAttempts = 2;
  static const Duration _retryDelay = Duration(milliseconds: 1500);

  static Future<Map<String, String>> _authHeaders({String? bearerToken}) async {
    String? token = bearerToken;
    if (token == null || token.isEmpty) {
      final user = FirebaseAuth.instance.currentUser;
      token = await user?.getIdToken();
    }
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
    String? bearerToken,
  }) async {
    final uri = Uri.parse('$baseUrl$path');
    final headers = await _authHeaders(bearerToken: bearerToken);
    late http.Response response;

    for (var attempt = 0; attempt < _maxAttempts; attempt++) {
      final request = http.Request(method, uri)..headers.addAll(headers);
      if (body != null) {
        request.body = jsonEncode(body);
      }
      try {
        final streamed = await request.send().timeout(timeout);
        response = await http.Response.fromStream(streamed).timeout(timeout);
      } on TimeoutException {
        throw const ApiException('The server took too long to respond.');
      } catch (_) {
        if (attempt + 1 >= _maxAttempts) {
          throw const ApiException(
            'Cannot reach the server. Check your connection and try again.',
          );
        }
        await Future<void>.delayed(_retryDelay);
        continue;
      }

      final transient = response.statusCode >= 502 && response.statusCode <= 504;
      if (!transient || attempt + 1 >= _maxAttempts) break;
      await Future<void>.delayed(_retryDelay);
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
    if (response.statusCode == 429) {
      message = 'Too many requests. Please wait a moment and try again.';
    } else if (response.statusCode >= 502 && response.statusCode <= 504) {
      message = 'The server is waking up. Please try again in a moment.';
    }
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

  static Future<Map<String, dynamic>> _getMap(
    String path, {
    String? bearerToken,
  }) async {
    final data = await _send('GET', path, bearerToken: bearerToken);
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

  static Future<Map<String, dynamic>> _patch(
    String path, [
    Map<String, dynamic>? body,
  ]) async {
    final data = await _send('PATCH', path, body: body);
    if (data is Map<String, dynamic>) return data;
    throw const ApiException('Unexpected response from server.');
  }

  static Future<Map<String, dynamic>> getProfile() => _getMap('/profile');

  static Future<Map<String, dynamic>> updateProfile(
    Map<String, dynamic> body,
  ) =>
      _put('/profile', body);

  static Future<String?> uploadProfilePhoto({
    required Uint8List bytes,
    required String fileName,
    String? contentType,
  }) async {
    final data = await _uploadDocument(
      '/profile/photo',
      bytes: bytes,
      fileName: fileName,
      contentType: contentType,
    );
    final url = (data['photoUrl'] ?? data['photoURL'] ?? '').toString().trim();
    return url.isEmpty ? null : url;
  }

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

  static Future<Map<String, dynamic>> getAmbulanceRequest(String id) =>
      _getMap('/ambulance-requests/$id');

  static Future<Map<String, dynamic>> updateAmbulanceStatus(
    String id,
    String status, {
    int? etaMinutes,
  }) =>
      _patch('/ambulance-requests/$id/status', {
        'status': status,
        ...?etaMinutes == null ? null : {'etaMinutes': etaMinutes},
      });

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

  static Future<String> sendEmergencyChat(String message) async {
    final data = await _post('/chat', {'message': message});
    return (data['reply'] ?? 'No response received.').toString();
  }

  static Future<ChatSendResult> sendEmergencyChatSession(
    String message, {
    String? sessionId,
  }) async {
    final data = await _post('/api/chat/send', {
      'message': message,
      'sessionId': sessionId,
    });
    return ChatSendResult.fromJson(data, fallbackSessionId: sessionId);
  }

  static Future<List<ChatSessionSummary>> getChatSessions() async {
    final data = await _send('GET', '/api/chat/sessions');
    final rawList = data is List
        ? data
        : (data is Map && data['sessions'] is List
              ? data['sessions'] as List
              : null);
    if (rawList == null) {
      throw const ApiException('Unexpected response from server.');
    }
    return rawList
        .whereType<Map>()
        .map((e) => ChatSessionSummary.fromJson(Map<String, dynamic>.from(e)))
        .where((s) => s.id.isNotEmpty)
        .toList();
  }

  static Future<ChatSessionDetail> getChatSession(String sessionId) async {
    final encodedId = Uri.encodeComponent(sessionId);
    final data = await _getMap('/api/chat/sessions/$encodedId');
    return ChatSessionDetail.fromJson(data, fallbackId: sessionId);
  }

  static Future<void> deleteChatSession(String sessionId) async {
    final encodedId = Uri.encodeComponent(sessionId);
    await deleteJson('/api/chat/sessions/$encodedId');
  }

  static Future<void> clearAllChatSessions() async {
    await deleteJson('/api/chat/sessions');
  }

  static Future<Map<String, dynamic>> analyzePrescription(
    String filePath,
    String medicineName,
  ) async {
    final uri = Uri.parse('$baseUrl/analyze-prescription');

    for (var attempt = 0; attempt < _maxAttempts; attempt++) {
      try {
        final user = FirebaseAuth.instance.currentUser;
        final token = await user?.getIdToken();
        if (token == null || token.isEmpty) {
          throw const ApiException(
            'You are not logged in. Please sign in again.',
            statusCode: 401,
          );
        }

        final request = http.MultipartRequest('POST', uri);
        request.headers['Authorization'] = 'Bearer $token';
        request.fields['medicine_name'] = medicineName;
        request.files.add(await http.MultipartFile.fromPath('file', filePath));

        final streamed = await request.send().timeout(timeout);
        final response = await http.Response.fromStream(streamed).timeout(timeout);

        final transient = response.statusCode >= 502 && response.statusCode <= 504;
        if (transient && attempt + 1 < _maxAttempts) {
          await Future<void>.delayed(_retryDelay);
          continue;
        }

        dynamic data;
        try {
          data = response.body.isNotEmpty ? jsonDecode(response.body) : null;
        } catch (_) {
          data = null;
        }

        if (response.statusCode >= 200 && response.statusCode < 300) {
          if (data is Map<String, dynamic>) return data;
          throw const ApiException('Unexpected response from server.');
        }

        String message = 'Request failed (${response.statusCode})';
        if (response.statusCode >= 502 && response.statusCode <= 504) {
          message = 'The server is waking up. Please try again in a moment.';
        }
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
      } on TimeoutException {
        if (attempt + 1 >= _maxAttempts) {
          throw const ApiException('The server took too long to respond.');
        }
        await Future<void>.delayed(_retryDelay);
      } on ApiException {
        rethrow;
      } catch (_) {
        if (attempt + 1 >= _maxAttempts) {
          throw const ApiException(
            'Cannot reach the server. Check your connection and try again.',
          );
        }
        await Future<void>.delayed(_retryDelay);
      }
    }

    throw const ApiException('Could not analyze prescription. Please try again.');
  }

  static Future<Map<String, dynamic>> getMap(String path) => _getMap(path);
  static Future<List<Map<String, dynamic>>> getList(String path) => _getList(path);
  static Future<Map<String, dynamic>> postJson(String path, Map<String, dynamic> body) => _post(path, body);
  static Future<Map<String, dynamic>> patchJson(String path, [Map<String, dynamic>? body]) => _patch(path, body);
  static Future<Map<String, dynamic>> deleteJson(String path) async {
    final data = await _send('DELETE', path);
    if (data is Map<String, dynamic>) return data;
    return <String, dynamic>{'ok': true};
  }

  // Marketplace / role
  static Future<Map<String, dynamic>> getMe({String? bearerToken}) =>
      _getMap('/api/me', bearerToken: bearerToken);

  static Future<Map<String, dynamic>?> getMyProviderProfile() async {
    try {
      return await _getMap('/api/providers/me');
    } on ApiException catch (e) {
      if (e.statusCode == 404) return null;
      rethrow;
    }
  }

  static Future<Map<String, dynamic>> upsertMyProviderProfile(Map<String, dynamic> body) =>
      _post('/api/providers/me', body);

  static Future<List<Map<String, dynamic>>> getMyListings() => _getList('/api/providers/listings');
  static Future<Map<String, dynamic>> createMyListing(Map<String, dynamic> body) =>
      _post('/api/providers/listings', body);
  static Future<Map<String, dynamic>> patchMyListing(String listingId, Map<String, dynamic> body) =>
      _patch('/api/providers/listings/$listingId', body);

  static Future<List<Map<String, dynamic>>> getProviderOrders() => _getList('/api/providers/orders');
  static Future<Map<String, dynamic>> patchProviderOrderStatus(
    String orderId, {
    required String status,
    String? notes,
  }) =>
      _patch('/api/providers/orders/$orderId/status', {
        'status': status,
        if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
      });

  static Future<List<Map<String, dynamic>>> getMarketplaceListings({String? type}) {
    final query = (type != null && type.isNotEmpty) ? '?type=${Uri.encodeQueryComponent(type)}' : '';
    return _getList('/api/marketplace/listings$query');
  }

  static Future<Map<String, dynamic>> createMarketplaceOrder(Map<String, dynamic> body) =>
      _post('/api/orders', body);
  static Future<List<Map<String, dynamic>>> getMyOrders() => _getList('/api/orders/me');
  static Future<Map<String, dynamic>> cancelMyOrder(String orderId) => _patch('/api/orders/$orderId/cancel');

  static Future<Map<String, dynamic>> initiateOrderPayment(
    String orderId, {
    required String method,
  }) =>
      _post('/api/orders/$orderId/payment/initiate', {'method': method});

  static Future<Map<String, dynamic>> verifyOrderPayment(
    String orderId, {
    required String paymentOrderId,
    required String signature,
    required String method,
    String? payerRef,
    bool simulateFailure = false,
  }) =>
      _post('/api/orders/$orderId/payment/verify', {
        'paymentOrderId': paymentOrderId,
        'signature': signature,
        'method': method,
        if (payerRef != null && payerRef.trim().isNotEmpty)
          'payerRef': payerRef.trim(),
        'simulateFailure': simulateFailure,
      });

  static Future<Map<String, dynamic>> purgeProviderKyc(String providerId) =>
      deleteJson('/api/admin/providers/$providerId/kyc');

  static Future<List<Map<String, dynamic>>> getAdminProviders({String? status}) {
    final query = (status != null && status.isNotEmpty) ? '?status=${Uri.encodeQueryComponent(status)}' : '';
    return _getList('/api/admin/providers$query');
  }

  static Future<Map<String, dynamic>> verifyProvider(String providerId) =>
      _post('/api/admin/providers/$providerId/verify', const {});
  static Future<Map<String, dynamic>> rejectProvider(String providerId, {required String rejectionReason}) =>
      _post('/api/admin/providers/$providerId/reject', {'rejectionReason': rejectionReason});
  static Future<List<Map<String, dynamic>>> getAdminUsers() => _getList('/api/admin/users');
  static Future<Map<String, dynamic>> banAdminUser(
    String uid, {
    String? reason,
  }) async {
    final encodedUid = Uri.encodeComponent(uid);
    final data = await _send(
      'POST',
      '/api/admin/users/$encodedUid/ban',
      body: {'reason': (reason ?? '').trim()},
    );
    if (data is Map<String, dynamic>) return data;
    return <String, dynamic>{'ok': true};
  }

  static Future<Map<String, dynamic>> unbanAdminUser(String uid) async {
    final encodedUid = Uri.encodeComponent(uid);
    final data = await _send('POST', '/api/admin/users/$encodedUid/unban');
    if (data is Map<String, dynamic>) return data;
    return <String, dynamic>{'ok': true};
  }

  static Future<Map<String, dynamic>> deleteAdminUser(String uid) {
    final encodedUid = Uri.encodeComponent(uid);
    return deleteJson('/api/admin/users/$encodedUid');
  }
  static Future<Map<String, dynamic>> getAdminOperations() => _getMap('/api/admin/operations');
  static Future<List<Map<String, dynamic>>> getAdminAuditLogs() => _getList('/api/admin/audit-logs');

  // Phase 4: Document uploads & signed URLs
  static MediaType _contentTypeForFileName(String fileName) {
    final ext = fileName.contains('.')
        ? fileName.split('.').last.toLowerCase()
        : '';
    switch (ext) {
      case 'jpg':
      case 'jpeg':
        return MediaType('image', 'jpeg');
      case 'png':
        return MediaType('image', 'png');
      case 'webp':
        return MediaType('image', 'webp');
      case 'pdf':
        return MediaType('application', 'pdf');
      default:
        return MediaType('application', 'octet-stream');
    }
  }

  static Future<Map<String, dynamic>> _uploadDocument(
    String path, {
    required Uint8List bytes,
    required String fileName,
    String fieldName = 'file',
    String? contentType,
  }) async {
    final uri = Uri.parse('$baseUrl$path');
    final user = FirebaseAuth.instance.currentUser;
    final token = await user?.getIdToken();
    if (token == null || token.isEmpty) {
      throw const ApiException(
        'You are not logged in. Please sign in again.',
        statusCode: 401,
      );
    }

    final resolvedContentType =
        (contentType != null && contentType.contains('/'))
            ? MediaType.parse(contentType.split(';').first.trim())
            : _contentTypeForFileName(fileName);

    final request = http.MultipartRequest('POST', uri);
    request.headers['Authorization'] = 'Bearer $token';
    request.files.add(
      http.MultipartFile.fromBytes(
        fieldName,
        bytes,
        filename: fileName,
        contentType: resolvedContentType,
      ),
    );

    late http.Response response;
    try {
      final streamed = await request.send().timeout(timeout);
      response = await http.Response.fromStream(streamed).timeout(timeout);
    } on TimeoutException {
      throw const ApiException('The upload took too long. Please try again.');
    } on ApiException {
      rethrow;
    } catch (_) {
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
      if (data is Map<String, dynamic>) return data;
      if (data is Map) return Map<String, dynamic>.from(data);
      return <String, dynamic>{};
    }

    String message = 'Request failed (${response.statusCode})';
    if (data is Map) {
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

  static Future<Map<String, dynamic>> uploadMyKycDocument({
    required Uint8List bytes,
    required String fileName,
  }) =>
      _uploadDocument('/api/providers/me/kyc', bytes: bytes, fileName: fileName);

  static Future<Map<String, dynamic>> getProviderKycUrl(String providerId) =>
      _getMap('/api/providers/$providerId/kyc');

  static Future<Map<String, dynamic>> uploadOrderReport(
    String orderId, {
    required Uint8List bytes,
    required String fileName,
  }) =>
      _uploadDocument(
        '/api/providers/orders/$orderId/report',
        bytes: bytes,
        fileName: fileName,
      );

  static Future<Map<String, dynamic>> getOrderReportUrl(
    String orderId, {
    bool download = false,
  }) =>
      _getMap(
        '/api/orders/$orderId/report${download ? '?download=true' : ''}',
      );

  static Future<Map<String, dynamic>> uploadOrderPrescription(
    String orderId, {
    required Uint8List bytes,
    required String fileName,
  }) =>
      _uploadDocument(
        '/api/orders/$orderId/prescription',
        bytes: bytes,
        fileName: fileName,
      );

  static Future<Map<String, dynamic>> getOrderPrescriptionUrl(String orderId) =>
      _getMap('/api/orders/$orderId/prescription');
}

class ChatSendResult {
  const ChatSendResult({
    required this.sessionId,
    required this.reply,
  });

  final String? sessionId;
  final String reply;

  factory ChatSendResult.fromJson(
    Map<String, dynamic> json, {
    String? fallbackSessionId,
  }) {
    final rawId = (json['sessionId'] ?? json['id'] ?? fallbackSessionId ?? '')
        .toString()
        .trim();
    return ChatSendResult(
      sessionId: rawId.isEmpty ? null : rawId,
      reply: (json['reply'] ?? 'No response received.').toString(),
    );
  }
}

class ChatSessionSummary {
  const ChatSessionSummary({
    required this.id,
    required this.title,
    required this.lastMessage,
    this.updatedAt,
  });

  final String id;
  final String title;
  final String lastMessage;
  final DateTime? updatedAt;

  factory ChatSessionSummary.fromJson(Map<String, dynamic> json) {
    final rawId = (json['id'] ?? json['sessionId'] ?? '').toString().trim();
    final rawTitle = (json['title'] ?? '').toString().trim();
    final rawPreview =
        (json['lastMessage'] ?? json['preview'] ?? '').toString().trim();
    final rawUpdated =
        (json['updatedAt'] ?? json['createdAt'] ?? '').toString().trim();
    return ChatSessionSummary(
      id: rawId,
      title: rawTitle.isEmpty ? 'Untitled conversation' : rawTitle,
      lastMessage: rawPreview,
      updatedAt: rawUpdated.isEmpty ? null : DateTime.tryParse(rawUpdated),
    );
  }
}

class ChatHistoryMessage {
  const ChatHistoryMessage({
    required this.role,
    required this.text,
    this.createdAt,
  });

  final String role;
  final String text;
  final DateTime? createdAt;

  bool get isUser => role.toLowerCase() == 'user';

  factory ChatHistoryMessage.fromJson(Map<String, dynamic> json) {
    final rawRole = (json['role'] ?? 'assistant').toString().trim();
    final rawText =
        (json['content'] ?? json['text'] ?? json['message'] ?? '').toString();
    final rawCreated = (json['createdAt'] ?? json['timestamp'] ?? '')
        .toString()
        .trim();
    return ChatHistoryMessage(
      role: rawRole,
      text: rawText,
      createdAt: rawCreated.isEmpty ? null : DateTime.tryParse(rawCreated),
    );
  }
}

class ChatSessionDetail {
  const ChatSessionDetail({
    required this.id,
    required this.title,
    required this.messages,
  });

  final String id;
  final String title;
  final List<ChatHistoryMessage> messages;

  factory ChatSessionDetail.fromJson(
    Map<String, dynamic> json, {
    String fallbackId = '',
  }) {
    final rawId =
        (json['id'] ?? json['sessionId'] ?? fallbackId).toString().trim();
    final rawTitle = (json['title'] ?? '').toString().trim();
    final rawMessages = json['messages'];
    final messages = rawMessages is List
        ? rawMessages
              .whereType<Map>()
              .map(
                (e) => ChatHistoryMessage.fromJson(
                  Map<String, dynamic>.from(e),
                ),
              )
              .toList()
        : const <ChatHistoryMessage>[];
    return ChatSessionDetail(
      id: rawId,
      title: rawTitle.isEmpty ? 'Untitled conversation' : rawTitle,
      messages: messages,
    );
  }
}
