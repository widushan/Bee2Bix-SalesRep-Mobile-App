import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../theme/bee2bix_theme.dart';

final NumberFormat _currencyFmt = NumberFormat('#,##0.00', 'en_US');
final NumberFormat _compactCurrencyFmt = NumberFormat('#,##0', 'en_US');

String formatLkr(num? amount, {bool compact = false}) {
  final value = (amount ?? 0).toDouble();
  final prefix = value < 0 ? '-LKR ' : 'LKR ';
  final absVal = value.abs();
  return '$prefix${compact ? _compactCurrencyFmt.format(absVal) : _currencyFmt.format(absVal)}';
}

String formatQty(num? value) {
  final v = (value ?? 0).toDouble();
  if ((v - v.roundToDouble()).abs() < 0.0001) {
    return v.round().toString();
  }
  return v
      .toStringAsFixed(2)
      .replaceFirst(RegExp(r'0+$'), '')
      .replaceFirst(RegExp(r'\.$'), '');
}

String formatIsoDate(dynamic isoValue, {bool includeTime = true}) {
  final raw = asString(isoValue).trim();
  if (raw.isEmpty) return '-';
  final parsed = DateTime.tryParse(raw)?.toLocal();
  if (parsed == null) return raw;
  return DateFormat(includeTime ? 'MMM d, yyyy hh:mm a' : 'MMM d, yyyy').format(parsed);
}

double asDouble(dynamic value, [double fallback = 0.0]) {
  if (value == null) return fallback;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString()) ?? fallback;
}

int asInt(dynamic value, [int fallback = 0]) {
  if (value == null) return fallback;
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value.toString()) ?? fallback;
}

String asString(dynamic value, [String fallback = '']) {
  if (value == null) return fallback;
  return value.toString();
}

bool asBool(dynamic value, [bool fallback = false]) {
  if (value == null) return fallback;
  if (value is bool) return value;
  if (value is num) return value != 0;
  final s = value.toString().toLowerCase();
  if (s == 'true' || s == '1' || s == 'yes') return true;
  if (s == 'false' || s == '0' || s == 'no') return false;
  return fallback;
}

Map<String, dynamic> asMap(dynamic value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) {
    return value.map((k, v) => MapEntry(k.toString(), v));
  }
  return <String, dynamic>{};
}

List<Map<String, dynamic>> asMapList(dynamic value) {
  if (value is List) {
    return value.map(asMap).toList();
  }
  return <Map<String, dynamic>>[];
}

String humanizeStatus(String status) {
  return status
      .replaceAll('_', ' ')
      .split(' ')
      .where((p) => p.isNotEmpty)
      .map((p) => '${p[0].toUpperCase()}${p.substring(1)}')
      .join(' ');
}

({Color bg, Color fg}) statusPalette(String status) {
  switch (status.toLowerCase()) {
    case 'approved':
    case 'delivered':
    case 'paid':
    case 'completed':
    case 'active':
      return (bg: BeeColors.emeraldSoft, fg: BeeColors.emerald);
    case 'out_for_delivery':
    case 'ready_for_delivery':
    case 'accepted':
    case 'partial':
      return (bg: BeeColors.skySoft, fg: BeeColors.sky);
    case 'pending':
    case 'unpaid':
      return (bg: BeeColors.amberSoft, fg: BeeColors.amber);
    case 'cancelled':
    case 'rejected':
    case 'suspended':
      return (bg: BeeColors.roseSoft, fg: BeeColors.rose);
    default:
      return (bg: BeeColors.lightGrey, fg: BeeColors.navy);
  }
}

/// Parses a scanned Bee2Bix Delivery QR payload ("BEE2BIX-DELIVERY|ORD-...|123456")
/// or raw 6-digit OTP into orderNumber (optional) and otp.
({String? orderNumber, String otp}) parseDeliveryQrOrOtp(String rawInput) {
  final trimmed = rawInput.trim();
  if (trimmed.contains('|')) {
    final parts = trimmed.split('|').map((s) => s.trim()).toList();
    if (parts.length >= 3 && parts[0].toUpperCase().contains('BEE2BIX')) {
      return (orderNumber: parts[1], otp: parts[2]);
    }
  }
  return (orderNumber: null, otp: trimmed);
}
