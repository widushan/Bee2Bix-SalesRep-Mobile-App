import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../api/salesrep_api.dart';
import '../utils/formatters.dart';

class SalesRepUser {
  const SalesRepUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.phone,
    this.distributorId,
    this.distributorName,
    this.salesRepId,
    this.salesRepIdNo,
  });

  final int id;
  final String name;
  final String email;
  final String role;
  final String? phone;
  final int? distributorId;
  final String? distributorName;
  final int? salesRepId;
  final String? salesRepIdNo;

  String get displayDistributor =>
      (distributorName != null && distributorName!.trim().isNotEmpty)
          ? distributorName!.trim()
          : 'Bee2Bix Distributor';

  factory SalesRepUser.fromJson(Map<String, dynamic> json) {
    return SalesRepUser(
      id: asInt(json['id']),
      name: asString(json['name'], 'Sales Representative'),
      email: asString(json['email']),
      role: asString(json['role']),
      phone: json['phone']?.toString(),
      distributorId: json['distributor_id'] == null ? null : asInt(json['distributor_id']),
      distributorName: json['distributor_name']?.toString(),
      salesRepId: json['sales_rep_id'] == null ? null : asInt(json['sales_rep_id']),
      salesRepIdNo: json['sales_rep_id_no']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'role': role,
        'phone': phone,
        'distributor_id': distributorId,
        'distributor_name': distributorName,
        'sales_rep_id': salesRepId,
        'sales_rep_id_no': salesRepIdNo,
      };
}

class AuthController extends ChangeNotifier {
  static const _kTokenKey = 'bee2bix_salesrep_token';
  static const _kUserKey = 'bee2bix_salesrep_user';
  static const _kBaseUrlKey = 'bee2bix_salesrep_base_url';

  bool _initializing = true;
  bool _hasSeenLanding = false;
  String? _token;
  SalesRepUser? _user;
  String _baseUrl = SalesRepApi.defaultBaseUrl;

  bool get initializing => _initializing;
  bool get isAuthenticated => _token != null && _token!.isNotEmpty && _user != null;
  bool get hasSeenLanding => _hasSeenLanding;
  SalesRepUser? get user => _user;
  String get baseUrl => _baseUrl;

  Future<void> initialize() async {
    _initializing = true;
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    _baseUrl = prefs.getString(_kBaseUrlKey) ?? SalesRepApi.defaultBaseUrl;
    _token = prefs.getString(_kTokenKey);

    final cachedUserRaw = prefs.getString(_kUserKey);
    if (cachedUserRaw != null && cachedUserRaw.isNotEmpty) {
      try {
        _user = SalesRepUser.fromJson(
          jsonDecode(cachedUserRaw) as Map<String, dynamic>,
        );
      } catch (_) {}
    }

    SalesRepApi.instance.configure(baseUrl: _baseUrl, token: _token);
    SalesRepApi.instance.onUnauthorized = () {
      _clearSession();
    };

    if (_token != null && _token!.isNotEmpty) {
      try {
        final res = await SalesRepApi.instance.me();
        final freshUser = SalesRepUser.fromJson(asMap(res['user']));
        if (freshUser.role != 'sales_rep') {
          await _clearSession();
        } else {
          _user = freshUser;
          _hasSeenLanding = true;
          await prefs.setString(_kUserKey, jsonEncode(freshUser.toJson()));
        }
      } on ApiException catch (e) {
        if (e.statusCode == 401 || e.statusCode == 403) {
          await _clearSession();
        }
      } catch (_) {
        if (_user != null) {
          _hasSeenLanding = true;
        }
      }
    }

    _initializing = false;
    notifyListeners();
  }

  void proceedFromLanding() {
    _hasSeenLanding = true;
    notifyListeners();
  }

  void returnToLanding() {
    _hasSeenLanding = false;
    notifyListeners();
  }

  Future<void> updateBaseUrl(String url) async {
    final normalized = url.trim().replaceAll(RegExp(r'/+$'), '');
    if (normalized.isEmpty) return;
    _baseUrl = normalized;
    SalesRepApi.instance.configure(baseUrl: _baseUrl, token: _token);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kBaseUrlKey, _baseUrl);
    notifyListeners();
  }

  Future<void> login({
    required String email,
    required String password,
    String? customBaseUrl,
  }) async {
    if (customBaseUrl != null && customBaseUrl.trim().isNotEmpty) {
      await updateBaseUrl(customBaseUrl);
    }

    final res = await SalesRepApi.instance.login(email: email, password: password);
    final token = asString(res['token']);
    final user = SalesRepUser.fromJson(asMap(res['user']));

    if (user.role != 'sales_rep') {
      SalesRepApi.instance.setToken(token);
      await SalesRepApi.instance.logout();
      SalesRepApi.instance.setToken(null);
      throw ApiException(
        'This app is exclusively for Bee2Bix Sales Representatives. Your account role is "${humanizeStatus(user.role)}".',
        statusCode: 403,
      );
    }

    _token = token;
    _user = user;
    _hasSeenLanding = true;
    SalesRepApi.instance.configure(baseUrl: _baseUrl, token: _token);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kTokenKey, token);
    await prefs.setString(_kUserKey, jsonEncode(user.toJson()));
    notifyListeners();
  }

  Future<void> logout({bool allDevices = false}) async {
    if (allDevices) {
      await SalesRepApi.instance.logoutAll();
    } else {
      await SalesRepApi.instance.logout();
    }
    await _clearSession();
  }

  Future<void> _clearSession() async {
    _token = null;
    _user = null;
    SalesRepApi.instance.setToken(null);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kTokenKey);
    await prefs.remove(_kUserKey);
    notifyListeners();
  }
}
