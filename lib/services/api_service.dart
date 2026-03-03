import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/loyalty_member.dart';
import '../models/loyalty_transaction.dart';
import 'api_config.dart';
import 'token_storage.dart';

class ApiResponse<T> {
  final bool success;
  final String? message;
  final String? error;
  final int statusCode;
  final T? data;

  ApiResponse({
    required this.success,
    required this.statusCode,
    this.message,
    this.error,
    this.data,
  });
}

class OtpRequestData {
  final String otpRef;
  final int expiresInSeconds;
  final String? devOtp;
  final String? channel;
  final String? destination;

  OtpRequestData({
    required this.otpRef,
    required this.expiresInSeconds,
    this.devOtp,
    this.channel,
    this.destination,
  });
}

class ApiService {
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;
  ApiService._internal();

  final TokenStorage _tokenStorage = TokenStorage();
  String? _accessToken;
  LoyaltyMember? _member;

  LoyaltyMember? get currentMember => _member;
  bool get isLoggedIn => _accessToken != null;

  Future<bool> restoreSession() async {
    _accessToken = await _tokenStorage.readAccessToken();
    if (_accessToken == null) return false;
    final me = await getMe();
    if (!me.success) {
      await logout();
      return false;
    }
    return true;
  }

  Future<void> logout() async {
    _accessToken = null;
    _member = null;
    await _tokenStorage.writeAccessToken(null);
  }

  Map<String, String> _headers({bool auth = true}) {
    final h = <String, String>{'Content-Type': 'application/json'};
    if (auth && _accessToken != null) {
      h['Authorization'] = 'Bearer $_accessToken';
    }
    return h;
  }

  Uri _uri(String path, [Map<String, String>? query]) {
    final base = Uri.parse(ApiConfig.apiUrl);
    final resolved = base.replace(
      path: '${base.path}$path',
      queryParameters: query,
    );
    return resolved;
  }

  ApiResponse<T> _err<T>(int status, String message, {String? error}) {
    return ApiResponse(
      success: false,
      statusCode: status,
      message: message,
      error: error,
    );
  }

  Future<ApiResponse<OtpRequestData>> requestOtp({
    required String memberNumber,
    required String phone,
    String channel = 'email',
  }) async {
    try {
      final res = await http.post(
        _uri('/loyalty/app/request-otp'),
        headers: _headers(auth: false),
        body: jsonEncode({
          'member_number': memberNumber,
          'phone': phone,
          'channel': channel,
        }),
      );

      Map<String, dynamic> parsed;
      try {
        parsed = (jsonDecode(res.body) as Map).cast<String, dynamic>();
      } catch (_) {
        return _err(
          res.statusCode,
          res.statusCode == 0
              ? 'Could not connect to server'
              : 'Failed to request OTP',
        );
      }
      if (res.statusCode >= 200 && res.statusCode < 300) {
        final data = (parsed['data'] as Map).cast<String, dynamic>();
        final otpRef = data['otp_ref']?.toString();
        final expires = data['expires_in_seconds'];
        final channel = data['channel']?.toString();
        final destination = data['destination']?.toString();
        if (otpRef == null || otpRef.trim().isEmpty) {
          return _err(res.statusCode, 'OTP reference missing');
        }
        return ApiResponse(
          success: true,
          statusCode: res.statusCode,
          data: OtpRequestData(
            otpRef: otpRef,
            expiresInSeconds: int.tryParse(expires?.toString() ?? '') ?? 300,
            devOtp: data['dev_otp']?.toString(),
            channel: channel,
            destination: destination,
          ),
        );
      }

      final message = parsed['message']?.toString() ?? 'Failed to request OTP';
      final details = parsed['details']?.toString();
      final error = parsed['error']?.toString();
      final combined = (details != null && details.trim().isNotEmpty)
          ? '$message — $details'
          : message;

      return _err(res.statusCode, combined, error: error);
    } catch (e) {
      return _err(0, 'Could not connect to server');
    }
  }

  Future<ApiResponse<LoyaltyMember>> login({
    required String memberNumber,
    required String phone,
    required String otpRef,
    required String otpCode,
  }) async {
    try {
      final res = await http.post(
        _uri('/loyalty/app/login'),
        headers: _headers(auth: false),
        body: jsonEncode({
          'member_number': memberNumber,
          'phone': phone,
          'otp_ref': otpRef,
          'otp_code': otpCode,
        }),
      );

      Map<String, dynamic> parsed;
      try {
        parsed = (jsonDecode(res.body) as Map).cast<String, dynamic>();
      } catch (_) {
        return _err(
          res.statusCode,
          res.statusCode == 0 ? 'Could not connect to server' : 'Login failed',
        );
      }
      if (res.statusCode >= 200 && res.statusCode < 300) {
        final data = (parsed['data'] as Map).cast<String, dynamic>();
        final token = data['access_token']?.toString();
        final memberJson = (data['member'] as Map).cast<String, dynamic>();
        _accessToken = token;
        await _tokenStorage.writeAccessToken(token);
        _member = LoyaltyMember.fromJson(memberJson);
        return ApiResponse(
          success: true,
          statusCode: res.statusCode,
          data: _member,
        );
      }

      final message = parsed['message']?.toString() ?? 'Login failed';
      final details = parsed['details']?.toString();
      final error = parsed['error']?.toString();
      final combined = (details != null && details.trim().isNotEmpty)
          ? '$message — $details'
          : message;
      return _err(res.statusCode, combined, error: error);
    } catch (e) {
      return _err(0, 'Could not connect to server');
    }
  }

  Future<ApiResponse<LoyaltyMember>> getMe() async {
    try {
      final res = await http.get(_uri('/loyalty/app/me'), headers: _headers());
      final parsed = jsonDecode(res.body) as Map<String, dynamic>;
      if (res.statusCode >= 200 && res.statusCode < 300) {
        final memberJson = (parsed['data'] as Map).cast<String, dynamic>();
        _member = LoyaltyMember.fromJson(memberJson);
        return ApiResponse(
          success: true,
          statusCode: res.statusCode,
          data: _member,
        );
      }
      return _err(
        res.statusCode,
        parsed['message']?.toString() ?? 'Failed to load profile',
      );
    } catch (e) {
      return _err(0, 'Could not connect to server');
    }
  }

  Future<ApiResponse<List<LoyaltyTransaction>>> getTransactions({
    int page = 1,
  }) async {
    try {
      final res = await http.get(
        _uri('/loyalty/app/transactions', {'page': '$page', 'per_page': '20'}),
        headers: _headers(),
      );
      final parsed = jsonDecode(res.body) as Map<String, dynamic>;
      if (res.statusCode >= 200 && res.statusCode < 300) {
        final data = (parsed['data'] as Map).cast<String, dynamic>();
        final tx = (data['transactions'] as List)
            .map(
              (e) => LoyaltyTransaction.fromJson(
                (e as Map).cast<String, dynamic>(),
              ),
            )
            .toList();
        return ApiResponse(success: true, statusCode: res.statusCode, data: tx);
      }
      return _err(
        res.statusCode,
        parsed['message']?.toString() ?? 'Failed to load transactions',
      );
    } catch (e) {
      return _err(0, 'Could not connect to server');
    }
  }

  Future<ApiResponse<List<Map<String, dynamic>>>> getPromotions() async {
    try {
      final res = await http.get(_uri('/promotions'), headers: _headers());

      Map<String, dynamic> parsed;
      try {
        parsed = (jsonDecode(res.body) as Map).cast<String, dynamic>();
      } catch (_) {
        return _err(
          res.statusCode,
          res.statusCode == 0
              ? 'Could not connect to server'
              : 'Failed to load promotions',
        );
      }

      if (res.statusCode >= 200 && res.statusCode < 300) {
        final list = (parsed['data'] as List?) ?? const [];
        return ApiResponse(
          success: true,
          statusCode: res.statusCode,
          data: list
              .map((e) => (e as Map).cast<String, dynamic>())
              .toList(growable: false),
        );
      }

      final message =
          parsed['message']?.toString() ?? 'Failed to load promotions';
      final details = parsed['details']?.toString();
      final error = parsed['error']?.toString();
      final combined = (details != null && details.trim().isNotEmpty)
          ? '$message — $details'
          : message;
      return _err(res.statusCode, combined, error: error);
    } catch (e) {
      return _err(0, 'Could not connect to server');
    }
  }

  Future<ApiResponse<List<Map<String, dynamic>>>> getRewards() async {
    try {
      final res = await http.get(
        _uri('/loyalty/app/rewards'),
        headers: _headers(),
      );

      Map<String, dynamic> parsed;
      try {
        parsed = (jsonDecode(res.body) as Map).cast<String, dynamic>();
      } catch (_) {
        return _err(
          res.statusCode,
          res.statusCode == 0
              ? 'Could not connect to server'
              : 'Failed to load rewards',
        );
      }

      if (res.statusCode >= 200 && res.statusCode < 300) {
        final list = (parsed['data'] as List?) ?? const [];
        return ApiResponse(
          success: true,
          statusCode: res.statusCode,
          data: list
              .map((e) => (e as Map).cast<String, dynamic>())
              .toList(growable: false),
        );
      }

      final message = parsed['message']?.toString() ?? 'Failed to load rewards';
      final details = parsed['details']?.toString();
      final error = parsed['error']?.toString();
      final combined = (details != null && details.trim().isNotEmpty)
          ? '$message — $details'
          : message;
      return _err(res.statusCode, combined, error: error);
    } catch (e) {
      return _err(0, 'Could not connect to server');
    }
  }

  Future<ApiResponse<Map<String, dynamic>>> redeemReward({
    required int productId,
    int quantity = 1,
  }) async {
    try {
      final res = await http.post(
        _uri('/loyalty/app/rewards/redeem'),
        headers: _headers(),
        body: jsonEncode({'product_id': productId, 'quantity': quantity}),
      );

      Map<String, dynamic> parsed;
      try {
        parsed = (jsonDecode(res.body) as Map).cast<String, dynamic>();
      } catch (_) {
        return _err(
          res.statusCode,
          res.statusCode == 0
              ? 'Could not connect to server'
              : 'Failed to redeem reward',
        );
      }

      if (res.statusCode >= 200 && res.statusCode < 300) {
        final data = (parsed['data'] as Map?)?.cast<String, dynamic>() ?? {};
        // Update cached member (best effort)
        if (data['member'] is Map) {
          try {
            _member = LoyaltyMember.fromJson(
              (data['member'] as Map).cast<String, dynamic>(),
            );
          } catch (_) {}
        }
        return ApiResponse(
          success: true,
          statusCode: res.statusCode,
          data: data,
        );
      }

      final message =
          parsed['message']?.toString() ?? 'Failed to redeem reward';
      final details = parsed['details']?.toString();
      final error = parsed['error']?.toString();
      final combined = (details != null && details.trim().isNotEmpty)
          ? '$message — $details'
          : message;
      return _err(res.statusCode, combined, error: error);
    } catch (e) {
      return _err(0, 'Could not connect to server');
    }
  }
}
