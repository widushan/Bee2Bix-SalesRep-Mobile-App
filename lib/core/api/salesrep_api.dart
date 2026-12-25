import 'dart:async';
import 'dart:convert';
import 'dart:ui';

import 'package:http/http.dart' as http;

import '../utils/formatters.dart';

class ApiException implements Exception {
  ApiException(
    this.message, {
    this.statusCode,
    this.code,
    this.fieldErrors = const {},
  });

  final String message;
  final int? statusCode;
  final String? code;
  final Map<String, String> fieldErrors;

  @override
  String toString() => message;
}

class SalesRepApi {
  SalesRepApi._();

  static final SalesRepApi instance = SalesRepApi._();

  static const String defaultBaseUrl = 'https://bee2bix.onrender.com/api/v1';

  String _baseUrl = defaultBaseUrl;
  String? _token;
  VoidCallback? onUnauthorized;

  String get baseUrl => _baseUrl;
  String? get token => _token;

  void configure({String? baseUrl, String? token}) {
    if (baseUrl != null && baseUrl.trim().isNotEmpty) {
      _baseUrl = baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    }
    _token = token;
  }

  void setToken(String? token) {
    _token = token;
  }

  Map<String, String> _headers({bool jsonBody = true}) {
    final headers = <String, String>{
      'Accept': 'application/json',
    };
    if (jsonBody) {
      headers['Content-Type'] = 'application/json';
    }
    if (_token != null && _token!.isNotEmpty) {
      headers['Authorization'] = 'Bearer $_token';
    }
    return headers;
  }

  Uri _uri(String path, [Map<String, dynamic>? query]) {
    final cleanPath = path.startsWith('/') ? path : '/$path';
    final uri = Uri.parse('$_baseUrl$cleanPath');
    if (query == null || query.isEmpty) return uri;
    final cleanQuery = <String, String>{};
    query.forEach((k, v) {
      if (v != null && v.toString().isNotEmpty) {
        cleanQuery[k] = v.toString();
      }
    });
    return uri.replace(queryParameters: cleanQuery.isEmpty ? null : cleanQuery);
  }

  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    Map<String, dynamic>? query,
    Map<String, dynamic>? body,
    Duration timeout = const Duration(seconds: 45),
  }) async {
    final uri = _uri(path, query);
    http.Response response;

    try {
      switch (method.toUpperCase()) {
        case 'GET':
          response = await http.get(uri, headers: _headers(jsonBody: false)).timeout(timeout);
        case 'POST':
          response = await http
              .post(uri, headers: _headers(), body: body == null ? null : jsonEncode(body))
              .timeout(timeout);
        case 'PATCH':
          response = await http
              .patch(uri, headers: _headers(), body: body == null ? null : jsonEncode(body))
              .timeout(timeout);
        case 'DELETE':
          response = await http.delete(uri, headers: _headers(jsonBody: false)).timeout(timeout);
        default:
          throw ApiException('Unsupported HTTP method: $method');
      }
    } on TimeoutException {
      throw ApiException(
        'Server took too long to respond (Render may be waking up). Please try again.',
      );
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Network error: Unable to reach Bee2Bix server. ($e)');
    }

    return _decodeResponse(response);
  }

  Map<String, dynamic> _decodeResponse(http.Response response) {
    Map<String, dynamic> data = {};
    if (response.body.isNotEmpty) {
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          data = decoded;
        }
      } catch (_) {}
    }

    if (response.statusCode == 401) {
      if (_token != null) {
        onUnauthorized?.call();
      }
      throw ApiException(
        asString(data['message'], 'Session expired. Please sign in again.'),
        statusCode: 401,
      );
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (data['ok'] == false) {
        throw ApiException(
          asString(data['message'], 'Request failed.'),
          statusCode: response.statusCode,
          code: data['code']?.toString(),
        );
      }
      return data;
    }

    final fieldErrors = <String, String>{};
    if (data['errors'] is Map) {
      (data['errors'] as Map).forEach((k, v) {
        if (v is List && v.isNotEmpty) {
          fieldErrors[k.toString()] = v.first.toString();
        } else if (v != null) {
          fieldErrors[k.toString()] = v.toString();
        }
      });
    }

    final firstFieldError = fieldErrors.values.isNotEmpty ? fieldErrors.values.first : null;
    final message = asString(
      data['message'],
      firstFieldError ??
          (response.statusCode >= 500
              ? 'Server error (HTTP ${response.statusCode}). Please try again.'
              : 'Request failed (HTTP ${response.statusCode}).'),
    );

    throw ApiException(
      firstFieldError != null && message == 'The given data was invalid.'
          ? firstFieldError
          : message,
      statusCode: response.statusCode,
      code: data['code']?.toString(),
      fieldErrors: fieldErrors,
    );
  }

  // ==================== AUTHENTICATION ====================

  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
    String deviceName = 'Bee2Bix SalesRep Mobile App',
  }) =>
      _request('POST', '/auth/login', body: {
        'email': email.trim(),
        'password': password,
        'device_name': deviceName,
      });

  Future<Map<String, dynamic>> me() => _request('GET', '/auth/me');

  Future<void> logout() async {
    try {
      await _request('POST', '/auth/logout');
    } catch (_) {}
  }

  Future<void> logoutAll() async {
    try {
      await _request('POST', '/auth/logout-all');
    } catch (_) {}
  }

  Future<Map<String, dynamic>> changePassword({
    required String currentPassword,
    required String password,
    required String passwordConfirmation,
  }) =>
      _request('POST', '/auth/change-password', body: {
        'current_password': currentPassword,
        'password': password,
        'password_confirmation': passwordConfirmation,
      });

  // ==================== SALES REP PORTAL ====================

  Future<Map<String, dynamic>> dashboard() => _request('GET', '/distributor/dashboard');

  Future<Map<String, dynamic>> orders({String? status}) =>
      _request('GET', '/distributor/orders', query: {
        if (status != null && status.isNotEmpty && status != 'all') 'status': status,
      });

  Future<Map<String, dynamic>> showOrder(int orderId) =>
      _request('GET', '/distributor/orders/$orderId');

  /// Confirms delivery using either a 6-digit OTP or the scanned QR payload
  /// ("BEE2BIX-DELIVERY|ORD-...|123456").
  Future<Map<String, dynamic>> confirmDelivery(int orderId, {required String otpOrQr}) =>
      _request('POST', '/distributor/orders/$orderId/confirm-delivery', body: {
        'otp': otpOrQr.trim(),
      });

  Future<Map<String, dynamic>> shopPayments({String? status}) =>
      _request('GET', '/distributor/shop-payments', query: {
        if (status != null && status.isNotEmpty && status != 'all') 'status': status,
      });

  Future<Map<String, dynamic>> approvePayment(int paymentId) =>
      _request('POST', '/distributor/shop-payments/$paymentId/approve');

  Future<Map<String, dynamic>> rejectPayment(int paymentId, {String? notes}) =>
      _request('POST', '/distributor/shop-payments/$paymentId/reject', body: {
        if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
      });

  Future<Map<String, dynamic>> stock({String? search}) =>
      _request('GET', '/distributor/stock', query: {
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      });
}
