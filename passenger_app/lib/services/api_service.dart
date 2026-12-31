import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  static const String baseUrl =
      'https://bajaj-raid-hailing-and-delivery.onrender.com/api';

  // ── Token storage ─────────────────────────────────────────────────────────
  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('jwt_access_token');
  }

  static Future<void> setToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('jwt_access_token', token);
  }

  static Future<void> clearToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('jwt_access_token');
    await prefs.remove('jwt_refresh_token');
  }

  static Future<Map<String, dynamic>> exchangeFirebaseSession({
    required String role,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return {
        'statusCode': 401,
        'data': {'error': 'No Firebase user is signed in.'}
      };
    }
    try {
      final idToken = await user.getIdToken(true);
      final response = await http
          .post(
            Uri.parse('$baseUrl/auth/firebase/exchange/'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'id_token': idToken, 'role': role}),
          )
          .timeout(const Duration(seconds: 30));
      final dynamic decoded;
      try {
        decoded = jsonDecode(response.body);
      } on FormatException {
        return {
          'statusCode': response.statusCode,
          'data': {
            'error':
                'Backend returned an unexpected response (HTTP ${response.statusCode}).'
          }
        };
      }
      if (decoded is! Map<String, dynamic>) {
        return {
          'statusCode': 502,
          'data': {'error': 'Backend returned an invalid response.'}
        };
      }
      final data = decoded;
      if (response.statusCode == 200) {
        final tokens = data['tokens'];
        if (tokens is! Map<String, dynamic> ||
            tokens['access'] is! String ||
            tokens['refresh'] is! String) {
          return {
            'statusCode': 502,
            'data': {'error': 'Backend response did not include valid session tokens.'}
          };
        }
        await setToken(tokens['access'] as String);
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('jwt_refresh_token', tokens['refresh'] as String);
      }
      return {'statusCode': response.statusCode, 'data': data};
    } catch (e) {
      return {
        'statusCode': 500,
        'data': {'error': 'Backend session exchange failed: $e'}
      };
    }
  }

  static Future<void> _refreshTokenIfNeeded() async {
    final prefs = await SharedPreferences.getInstance();
    final access = prefs.getString('jwt_access_token');
    final refresh = prefs.getString('jwt_refresh_token');
    if (access == null || refresh == null) return;

    final parts = access.split('.');
    if (parts.length != 3) return;
    Map<String, dynamic> claims;
    try {
      claims = jsonDecode(
        utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
      ) as Map<String, dynamic>;
    } on FormatException {
      return;
    }
    final expiry = claims['exp'];
    if (expiry is! num ||
        expiry > DateTime.now().millisecondsSinceEpoch ~/ 1000 + 60) {
      return;
    }

    final response = await http
        .post(
          Uri.parse('$baseUrl/auth/token/refresh/'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'refresh': refresh}),
        )
        .timeout(const Duration(seconds: 30));
    if (response.statusCode != 200) {
      await prefs.remove('jwt_access_token');
      await prefs.remove('jwt_refresh_token');
      return;
    }
    final data = jsonDecode(response.body);
    await prefs.setString('jwt_access_token', data['access']);
    if (data['refresh'] != null) {
      await prefs.setString('jwt_refresh_token', data['refresh']);
    }
  }

  static Future<Map<String, String>> _authHeaders() async {
    await _refreshTokenIfNeeded();
    final token = await getToken();
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  static Future<Map<String, dynamic>> registerFcmToken(String token) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/notifications/tokens/register/'),
            headers: await _authHeaders(),
            body: jsonEncode({'token': token, 'device_type': 'android'}),
          )
          .timeout(const Duration(seconds: 30));
      final data = jsonDecode(response.body);
      return {'statusCode': response.statusCode, 'data': data};
    } catch (error) {
      return {
        'statusCode': 500,
        'data': {'error': 'FCM token registration failed: $error'}
      };
    }
  }

  // ── Auth ──────────────────────────────────────────────────────────────────

  static Future<Map<String, dynamic>> register({
    required String username,
    required String phoneNumber,
    required String password,
    required String fullName,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/auth/register/'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'username': username,
              'phone_number': phoneNumber,
              'password': password,
              'full_name': fullName,
              'role': 'passenger',
            }),
          )
          .timeout(const Duration(seconds: 60));
      final data = jsonDecode(response.body);
      if (response.statusCode == 201 && data['tokens'] != null) {
        await setToken(data['tokens']['access']);
      }
      return {'statusCode': response.statusCode, 'data': data};
    } catch (e) {
      return {
        'statusCode': 500,
        'data': {'error': 'Network error: $e'}
      };
    }
  }

  static Future<Map<String, dynamic>> login(
      String username, String password) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/auth/login/'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'username': username, 'password': password}),
          )
          .timeout(const Duration(seconds: 60));
      final data = jsonDecode(response.body);
      if (response.statusCode == 200 && data['tokens'] != null) {
        await setToken(data['tokens']['access']);
      }
      return {'statusCode': response.statusCode, 'data': data};
    } catch (e) {
      return {
        'statusCode': 500,
        'data': {'error': 'Network error: $e'}
      };
    }
  }

  static Future<Map<String, dynamic>?> getProfile() async {
    try {
      final headers = await _authHeaders();
      final response = await http
          .get(Uri.parse('$baseUrl/auth/profile/'), headers: headers)
          .timeout(const Duration(seconds: 30));
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
    } catch (_) {}
    return null;
  }

  // ── Landmarks ─────────────────────────────────────────────────────────────

  static Future<List<dynamic>> searchLandmarks(String query) async {
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/gis/landmarks/?search=$query'))
          .timeout(const Duration(seconds: 30));
      if (response.statusCode == 200) return jsonDecode(response.body);
    } catch (_) {}
    return [];
  }

  static Future<List<dynamic>> getNearestLandmarks(
      double lat, double lng) async {
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/gis/landmarks/nearest/?lat=$lat&lng=$lng'))
          .timeout(const Duration(seconds: 30));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['nearest_landmarks'] ?? [];
      }
    } catch (_) {}
    return [];
  }

  // ── Fare estimate ─────────────────────────────────────────────────────────

  static Future<Map<String, dynamic>> estimateFare({
    required double pickupLat,
    required double pickupLng,
    required double dropoffLat,
    required double dropoffLng,
    bool isDelivery = false,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/gis/estimate-fare/'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'pickup_latitude': pickupLat,
              'pickup_longitude': pickupLng,
              'dropoff_latitude': dropoffLat,
              'dropoff_longitude': dropoffLng,
              'is_delivery': isDelivery,
            }),
          )
          .timeout(const Duration(seconds: 30));
      return jsonDecode(response.body);
    } catch (e) {
      return {'error': 'Network error: $e'};
    }

    static Future<Map<String, dynamic>> optimizeRoute({
      required double pickupLat,
      required double pickupLng,
      required double dropoffLat,
      required double dropoffLng,
      bool isDelivery = false,
      String goal = 'balanced',
    }) async {
      try {
        final response = await http
            .post(
              Uri.parse('$baseUrl/gis/optimize-route/'),
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode({
                'pickup_latitude': pickupLat,
                'pickup_longitude': pickupLng,
                'dropoff_latitude': dropoffLat,
                'dropoff_longitude': dropoffLng,
                'is_delivery': isDelivery,
                'goal': goal,
              }),
            )
            .timeout(const Duration(seconds: 30));
        return {
          'statusCode': response.statusCode,
          'data': jsonDecode(response.body),
        };
      } catch (error) {
        return {
          'statusCode': 500,
          'data': {'error': 'Route optimization failed: $error'},
        };
      }
    }
  }

  // ── Trips ─────────────────────────────────────────────────────────────────

  static Future<Map<String, dynamic>> requestTrip({
    required String tripType,
    required String pickupLandmark,
    required String dropoffLandmark,
    required double pickupLat,
    required double pickupLng,
    required double dropoffLat,
    required double dropoffLng,
    String? packageNote,
    String? recipientName,
    String? recipientPhone,
    String? scheduledFor,
    String? promoCode,
    bool insuranceOpted = false,
    bool carpoolOptIn = false,
    String paymentMethod = 'cash',
    double? bidAmount,
  }) async {
    try {
      final headers = await _authHeaders();
      final response = await http
          .post(
            Uri.parse('$baseUrl/trips/request/'),
            headers: headers,
            body: jsonEncode({
              'trip_type': tripType,
              'pickup_landmark_name': pickupLandmark,
              'dropoff_landmark_name': dropoffLandmark,
              'pickup_latitude': pickupLat,
              'pickup_longitude': pickupLng,
              'dropoff_latitude': dropoffLat,
              'dropoff_longitude': dropoffLng,
              if (packageNote != null) 'package_note': packageNote,
              if (recipientName != null) 'recipient_name': recipientName,
              if (recipientPhone != null) 'recipient_phone': recipientPhone,
              'payment_method': paymentMethod,
              'insurance_opted': insuranceOpted,
              'carpool_opt_in': carpoolOptIn,
              if (bidAmount != null) 'bid_amount_etb': bidAmount,
              if (scheduledFor != null) 'scheduled_for': scheduledFor,
              if (promoCode != null && promoCode.trim().isNotEmpty)
                'promo_code': promoCode.trim().toUpperCase(),
            }),
          )
          .timeout(const Duration(seconds: 60));
      return {
        'statusCode': response.statusCode,
        'data': jsonDecode(response.body)
      };
    } catch (e) {
      return {
        'statusCode': 500,
        'data': {'error': 'Network error: $e'}
      };
    }
  }

  static Future<Map<String, dynamic>?> getTripStatus(String tripId) async {
    final headers = await _authHeaders();
    final response = await http
        .get(Uri.parse('$baseUrl/trips/$tripId/'), headers: headers)
        .timeout(const Duration(seconds: 20));
    if (response.statusCode != 200) {
      throw StateError('Trip status request failed (${response.statusCode}).');
    }
    final data = jsonDecode(response.body);
    if (data is! Map<String, dynamic>) {
      throw const FormatException('Trip status response is invalid.');
    }
    return data;
  }

  static Future<Map<String, dynamic>> respondToCarpoolMatch({
    required String matchId,
    required bool accept,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/trips/carpool/$matchId/response/'),
            headers: await _authHeaders(),
            body: jsonEncode({'accept': accept}),
          )
          .timeout(const Duration(seconds: 30));
      return {
        'statusCode': response.statusCode,
        'data': jsonDecode(response.body),
      };
    } catch (error) {
      return {
        'statusCode': 500,
        'data': {'error': 'Carpool response failed: $error'},
      };
    }
  }

  static Future<Map<String, dynamic>> confirmTripPayment(
      String tripId, String paymentMethod) async {
    try {
      final headers = await _authHeaders();
      final response = await http
          .post(
            Uri.parse('$baseUrl/trips/$tripId/payment/'),
            headers: headers,
            body: jsonEncode({'payment_method': paymentMethod}),
          )
          .timeout(const Duration(seconds: 30));
      return {
        'statusCode': response.statusCode,
        'data': jsonDecode(response.body),
      };
    } catch (e) {
      return {
        'statusCode': 500,
        'data': {'error': 'Network error: $e'},
      };
    }
  }

  static Future<Map<String, dynamic>> confirmFareAdjustment(
    String tripId,
    String action,
  ) async {
    final headers = await _authHeaders();
    final response = await http
        .post(
          Uri.parse('$baseUrl/trips/$tripId/fare-adjustment/'),
          headers: headers,
          body: jsonEncode({'action': action}),
        )
        .timeout(const Duration(seconds: 30));
    return {
      'statusCode': response.statusCode,
      'data': jsonDecode(response.body),
    };
  }

  static Future<Map<String, dynamic>> cancelTrip(
      String tripId, String reason) async {
    try {
      final headers = await _authHeaders();
      final response = await http
          .post(
            Uri.parse('$baseUrl/trips/$tripId/cancel/'),
            headers: headers,
            body: jsonEncode({'reason': reason}),
          )
          .timeout(const Duration(seconds: 30));
      return {
        'statusCode': response.statusCode,
        'data': jsonDecode(response.body)
      };
    } catch (e) {
      return {
        'statusCode': 500,
        'data': {'error': 'Network error: $e'}
      };
    }
  }

  static Future<List<dynamic>> getTripHistory() async {
    final headers = await _authHeaders();
    final response = await http
        .get(Uri.parse('$baseUrl/trips/history/'), headers: headers)
        .timeout(const Duration(seconds: 30));
    if (response.statusCode != 200) {
      throw StateError('Trip history request failed (${response.statusCode}).');
    }
    final data = jsonDecode(response.body);
    if (data is! List<dynamic>) {
      throw const FormatException('Trip history response is invalid.');
    }
    return data;
  }

  static Future<Map<String, dynamic>> getTripReceipt(String tripId) async {
    try {
      final headers = await _authHeaders();
      final response = await http
          .get(Uri.parse('$baseUrl/trips/$tripId/receipt/'), headers: headers)
          .timeout(const Duration(seconds: 30));
      return jsonDecode(response.body);
    } catch (e) {
      return {'error': 'Network error: $e'};
    }
  }

  static Future<Map<String, dynamic>> submitRating(
      String tripId, int score, String comment) async {
    try {
      final headers = await _authHeaders();
      final response = await http
          .post(
            Uri.parse('$baseUrl/trips/$tripId/rate/'),
            headers: headers,
            body: jsonEncode({'score': score, 'comment': comment}),
          )
          .timeout(const Duration(seconds: 30));
      return {
        'statusCode': response.statusCode,
        'data': jsonDecode(response.body)
      };
    } catch (e) {
      return {
        'statusCode': 500,
        'data': {'error': 'Network error: $e'}
      };
    }
  }

  static Future<Map<String, dynamic>> triggerSos(
      String tripId, double lat, double lng) async {
    try {
      final headers = await _authHeaders();
      final response = await http
          .post(
            Uri.parse('$baseUrl/trips/$tripId/sos/'),
            headers: headers,
            body: jsonEncode({'latitude': lat, 'longitude': lng}),
          )
          .timeout(const Duration(seconds: 30));
      return {
        'statusCode': response.statusCode,
        'data': jsonDecode(response.body)
      };
    } catch (e) {
      return {
        'statusCode': 500,
        'data': {'error': 'Network error: $e'}
      };
    }
  }

  static Future<Map<String, dynamic>> getFilteredTripHistory({
    String? startDate,
    String? endDate,
    String? tripType,
    String? paymentMethod,
    String? status,
    double? minDriverRating,
  }) async {
    final headers = await _authHeaders();
    final params = <String, String>{};
    if (startDate != null) params['start_date'] = startDate;
    if (endDate != null) params['end_date'] = endDate;
    if (tripType != null) params['trip_type'] = tripType;
    if (paymentMethod != null) params['payment_method'] = paymentMethod;
    if (status != null) params['status'] = status;
    if (minDriverRating != null) {
      params['min_driver_rating'] = minDriverRating.toString();
    }
    final uri = Uri.parse('$baseUrl/trips/history/filtered/')
        .replace(queryParameters: params);
    final response = await http
        .get(uri, headers: headers)
        .timeout(const Duration(seconds: 30));
    return {
      'statusCode': response.statusCode,
      'data': jsonDecode(response.body)
    };
  }

  static Future<Map<String, dynamic>> createLostAndFoundReport({
    required String tripId,
    required String category,
    required String description,
  }) async {
    final headers = await _authHeaders();
    final response = await http
        .post(
          Uri.parse('$baseUrl/trips/lost-and-found/'),
          headers: headers,
          body: jsonEncode({
            'trip_id': tripId,
            'category': category,
            'description': description,
          }),
        )
        .timeout(const Duration(seconds: 30));
    return {
      'statusCode': response.statusCode,
      'data': jsonDecode(response.body),
    };
  }

  static Future<Map<String, dynamic>> getFavorites() async {
    final headers = await _authHeaders();
    final response = await http
        .get(Uri.parse('$baseUrl/auth/favorites/'), headers: headers)
        .timeout(const Duration(seconds: 30));
    return {
      'statusCode': response.statusCode,
      'data': jsonDecode(response.body)
    };
  }

  static Future<Map<String, dynamic>> addFavorite({
    required String nickname,
    required String landmarkName,
    required double latitude,
    required double longitude,
  }) async {
    final headers = await _authHeaders();
    final response = await http
        .post(
          Uri.parse('$baseUrl/auth/favorites/'),
          headers: headers,
          body: jsonEncode({
            'nickname': nickname,
            'landmark_name': landmarkName,
            'latitude': latitude,
            'longitude': longitude,
          }),
        )
        .timeout(const Duration(seconds: 30));
    return {
      'statusCode': response.statusCode,
      'data': jsonDecode(response.body)
    };
  }

  static Future<Map<String, dynamic>> deleteFavorite(String favoriteId) async {
    final headers = await _authHeaders();
    final response = await http
        .delete(
          Uri.parse('$baseUrl/auth/favorites/').replace(
            queryParameters: {'id': favoriteId},
          ),
          headers: headers,
        )
        .timeout(const Duration(seconds: 30));
    return {
      'statusCode': response.statusCode,
      'data': jsonDecode(response.body)
    };
  }

  static Future<Map<String, dynamic>> applyReferral(String referralCode) async {
    final headers = await _authHeaders();
    final response = await http
        .post(
          Uri.parse('$baseUrl/auth/referral/apply/'),
          headers: headers,
          body: jsonEncode({'referral_code': referralCode}),
        )
        .timeout(const Duration(seconds: 30));
    return {
      'statusCode': response.statusCode,
      'data': jsonDecode(response.body)
    };
  }

  static Future<Map<String, dynamic>> getReferralStatus() async {
    final headers = await _authHeaders();
    final response = await http
        .get(Uri.parse('$baseUrl/auth/referral/status/'), headers: headers)
        .timeout(const Duration(seconds: 30));
    return {
      'statusCode': response.statusCode,
      'data': jsonDecode(response.body)
    };
  }

  static Future<Map<String, dynamic>> getPassengerRewardStatus() async {
    try {
      final headers = await _authHeaders();
      final response = await http
          .get(Uri.parse('$baseUrl/trips/rewards/status/'), headers: headers)
          .timeout(const Duration(seconds: 30));
      return {
        'statusCode': response.statusCode,
        'data': jsonDecode(response.body),
      };
    } catch (error) {
      return {
        'statusCode': 500,
        'data': {'error': 'Could not load loyalty rewards: $error'},
      };
    }
  }

  static Future<List<dynamic>> getTripChat(String tripId) async {
    final headers = await _authHeaders();
    final response = await http
        .get(Uri.parse('$baseUrl/trips/$tripId/chat/'), headers: headers)
        .timeout(const Duration(seconds: 30));
    final data = jsonDecode(response.body);
    if (response.statusCode != 200) {
      final message = data is Map ? data['error']?.toString() : null;
      throw StateError(message ?? 'Could not load trip messages.');
    }
    if (data is! List) {
      throw StateError('The trip messages response was invalid.');
    }
    return data;
  }

  static Future<Map<String, dynamic>> sendTripChat(
    String tripId,
    String message, {
    bool isQuickReply = false,
  }) async {
    final headers = await _authHeaders();
    final response = await http
        .post(
          Uri.parse('$baseUrl/trips/$tripId/chat/'),
          headers: headers,
          body: jsonEncode({
            'message': message,
            'is_quick_reply': isQuickReply,
          }),
        )
        .timeout(const Duration(seconds: 30));
    return {
      'statusCode': response.statusCode,
      'data': jsonDecode(response.body)
    };
  }
}
