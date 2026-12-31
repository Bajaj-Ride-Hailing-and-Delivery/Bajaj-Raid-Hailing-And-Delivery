import 'dart:convert';
import 'package:driver_app/models/vehicle_type_option.dart';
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
            'data': {
              'error': 'Backend response did not include valid session tokens.'
            }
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

  static Future<void> clearToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('jwt_access_token');
    await prefs.remove('jwt_refresh_token');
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
              'role': 'driver',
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

  // ── Driver Profile ────────────────────────────────────────────────────────

  static Future<Map<String, dynamic>> getProfile() async {
    final headers = await _authHeaders();
    final response = await http
        .get(Uri.parse('$baseUrl/auth/profile/'), headers: headers)
        .timeout(const Duration(seconds: 30));
    if (response.statusCode != 200) {
      throw StateError(
        'Driver profile request failed (${response.statusCode}).',
      );
    }
    final data = jsonDecode(response.body);
    if (data is! Map<String, dynamic>) {
      throw const FormatException('Driver profile response is invalid.');
    }
    return data;
  }

  static Future<Map<String, dynamic>> updateProfile({
    String? fullName,
    String? emergencyContact,
    String? fcmToken,
  }) async {
    try {
      final headers = await _authHeaders();
      final body = <String, dynamic>{};
      if (fullName != null) body['full_name'] = fullName;
      if (emergencyContact != null)
        body['emergency_contact'] = emergencyContact;
      if (fcmToken != null) body['fcm_token'] = fcmToken;

      final response = await http
          .put(
            Uri.parse('$baseUrl/auth/profile/'),
            headers: headers,
            body: jsonEncode(body),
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

  static Future<Map<String, dynamic>> updateDriverProfile({
    String? fullName,
    String? email,
    String? licenseNumber,
    String? kebeleIdNumber,
    String? vehicleType,
    String? vehiclePlate,
    String? vehicleColor,
    String? vehicleModel,
    String? address,
    String? dateOfBirth,
    int? vehicleProductionYear,
    String? profilePhotoUrl,
    String? vehiclePhotoUrl,
    String? fcmToken,
    String? lastOilChangeDate,
    String? vehicleInspectionExpiry,
    String? insuranceRenewalDate,
  }) async {
    try {
      final headers = await _authHeaders();
      final body = <String, dynamic>{};
      if (fullName != null) body['full_name'] = fullName;
      if (licenseNumber != null) body['license_number'] = licenseNumber;
      if (kebeleIdNumber != null) body['kebele_id_number'] = kebeleIdNumber;
      if (vehicleType != null) body['vehicle_type'] = vehicleType;
      if (vehiclePlate != null) body['vehicle_plate_number'] = vehiclePlate;
      if (vehicleColor != null) body['vehicle_color'] = vehicleColor;
      if (vehicleModel != null) body['vehicle_model'] = vehicleModel;
      if (address != null) body['address'] = address;
      if (dateOfBirth != null) body['date_of_birth'] = dateOfBirth;
      if (vehicleProductionYear != null) {
        body['vehicle_production_year'] = vehicleProductionYear;
      }
      if (profilePhotoUrl != null) body['profile_photo_url'] = profilePhotoUrl;
      if (vehiclePhotoUrl != null) body['vehicle_photo_url'] = vehiclePhotoUrl;
      if (fcmToken != null) body['fcm_token'] = fcmToken;
      if (lastOilChangeDate != null)
        body['last_oil_change_date'] = lastOilChangeDate;
      if (vehicleInspectionExpiry != null)
        body['vehicle_inspection_expiry'] = vehicleInspectionExpiry;
      if (insuranceRenewalDate != null)
        body['insurance_renewal_date'] = insuranceRenewalDate;
      final requestBody = <String, dynamic>{'driver_profile': body};
      if (email != null) requestBody['email'] = email;

      final response = await http
          .put(
            Uri.parse('$baseUrl/auth/profile/'),
            headers: headers,
            body: jsonEncode(requestBody),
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

  // ── Driver Status ─────────────────────────────────────────────────────────

  static Future<Map<String, dynamic>> toggleOnlineStatus(bool isOnline) async {
    try {
      final headers = await _authHeaders();
      final response = await http
          .post(
            Uri.parse('$baseUrl/auth/driver/toggle-online/'),
            headers: headers,
            body: jsonEncode({'is_online': isOnline}),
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

  // ── Trips ─────────────────────────────────────────────────────────────────

  static Future<Map<String, dynamic>> getAvailableTrips() async {
    try {
      final headers = await _authHeaders();
      final response = await http
          .get(Uri.parse('$baseUrl/trips/available/'), headers: headers)
          .timeout(const Duration(seconds: 20));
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

  static Future<Map<String, dynamic>> acceptTrip(String tripId) async {
    try {
      final headers = await _authHeaders();
      final response = await http
          .post(
            Uri.parse('$baseUrl/trips/$tripId/accept/'),
            headers: headers,
            body: jsonEncode({}),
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

  static Future<Map<String, dynamic>> updateTripStatus(
      String tripId, String status) async {
    try {
      final headers = await _authHeaders();
      final response = await http
          .post(
            Uri.parse('$baseUrl/trips/$tripId/status/'),
            headers: headers,
            body: jsonEncode({'status': status}),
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

  static Future<Map<String, dynamic>> recalculateTripFare({
    required String tripId,
    required double actualDistanceKm,
    required double actualDurationMinutes,
  }) async {
    try {
      final headers = await _authHeaders();
      final response = await http
          .post(
            Uri.parse('$baseUrl/trips/$tripId/recalculate-fare/'),
            headers: headers,
            body: jsonEncode({
              'actual_distance_km': actualDistanceKm,
              'actual_duration_minutes': actualDurationMinutes,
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
        'data': {'error': 'Network error: $error'},
      };
    }
  }

  static Future<Map<String, dynamic>> verifyDeliveryOtp(
      String tripId, String deliveryCode) async {
    try {
      final headers = await _authHeaders();
      final response = await http
          .post(
            Uri.parse('$baseUrl/trips/$tripId/verify-otp/'),
            headers: headers,
            body: jsonEncode({'delivery_code': deliveryCode}),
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

  static Future<Map<String, dynamic>> completeTrip(String tripId) async {
    try {
      final headers = await _authHeaders();
      final response = await http
          .post(
            Uri.parse('$baseUrl/trips/$tripId/complete/'),
            headers: headers,
            body: jsonEncode({}),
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

  static Future<Map<String, dynamic>?> getTripDetails(String tripId) async {
    final headers = await _authHeaders();
    final response = await http
        .get(Uri.parse('$baseUrl/trips/$tripId/'), headers: headers)
        .timeout(const Duration(seconds: 20));
    if (response.statusCode != 200) return null;
    final data = jsonDecode(response.body);
    if (data is! Map<String, dynamic>) {
      throw const FormatException('Trip details response is invalid.');
    }
    return data;
  }

  static Future<Map<String, dynamic>> getTripDetailsResult(
      String tripId) async {
    try {
      final headers = await _authHeaders();
      final response = await http
          .get(Uri.parse('$baseUrl/trips/$tripId/'), headers: headers)
          .timeout(const Duration(seconds: 20));
      final data = jsonDecode(response.body);
      return {
        'statusCode': response.statusCode,
        'data': data,
      };
    } catch (error) {
      return {
        'statusCode': 500,
        'data': {'error': 'Trip refresh failed: $error'},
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

  // ── Earnings ──────────────────────────────────────────────────────────────

  static Future<Map<String, dynamic>> getEarnings({
    String? startDate,
    String? endDate,
  }) async {
    try {
      final headers = await _authHeaders();
      var url = '$baseUrl/trips/earnings/';
      final params = <String>[];
      if (startDate != null) params.add('start_date=$startDate');
      if (endDate != null) params.add('end_date=$endDate');
      if (params.isNotEmpty) url += '?${params.join('&')}';

      final response = await http
          .get(Uri.parse(url), headers: headers)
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

  static Future<Map<String, dynamic>> saveDriverDocumentUrl({
    required String documentType,
    required String documentUrl,
    required String label,
  }) async {
    final headers = await _authHeaders();
    final response = await http
        .post(
          Uri.parse('$baseUrl/auth/driver/documents/upload/'),
          headers: headers,
          body: jsonEncode({
            'doc_type': documentType,
            'document_url': documentUrl,
            'document_label': label,
          }),
        )
        .timeout(const Duration(seconds: 30));
    return {
      'statusCode': response.statusCode,
      'data': jsonDecode(response.body),
    };
  }

  static Future<List<VehicleTypeOption>> getVehicleTypes() async {
    final response = await http
        .get(Uri.parse('$baseUrl/auth/vehicle-types/'))
        .timeout(const Duration(seconds: 30));
    if (response.statusCode != 200) {
      throw StateError(
        'Vehicle catalog request failed (${response.statusCode}).',
      );
    }
    final data = jsonDecode(response.body);
    if (data is! List) {
      throw const FormatException('Vehicle catalog response is invalid.');
    }
    return data
        .whereType<Map<String, dynamic>>()
        .map(VehicleTypeOption.fromJson)
        .toList();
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

  // ── SOS ───────────────────────────────────────────────────────────────────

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

  static Future<Map<String, dynamic>> sendHeartbeat({
    required double latitude,
    required double longitude,
    required bool isOnline,
  }) async {
    final headers = await _authHeaders();
    final response = await http
        .post(
          Uri.parse('$baseUrl/auth/heartbeat/'),
          headers: headers,
          body: jsonEncode({
            'latitude': latitude,
            'longitude': longitude,
            'is_online': isOnline,
          }),
        )
        .timeout(const Duration(seconds: 30));
    return {
      'statusCode': response.statusCode,
      'data': jsonDecode(response.body)
    };
  }

  static Future<Map<String, dynamic>> getEnhancedEarnings() async {
    final headers = await _authHeaders();
    final response = await http
        .get(Uri.parse('$baseUrl/trips/earnings/enhanced/'), headers: headers)
        .timeout(const Duration(seconds: 30));
    return {
      'statusCode': response.statusCode,
      'data': jsonDecode(response.body)
    };
  }

  static Future<Map<String, dynamic>> recalculateFare(
    String tripId,
    double actualDistanceKm,
    double actualDurationMinutes,
  ) async {
    final headers = await _authHeaders();
    final response = await http
        .post(
          Uri.parse('$baseUrl/trips/$tripId/recalculate-fare/'),
          headers: headers,
          body: jsonEncode({
            'actual_distance_km': actualDistanceKm,
            'actual_duration_minutes': actualDurationMinutes,
          }),
        )
        .timeout(const Duration(seconds: 30));
    return {
      'statusCode': response.statusCode,
      'data': jsonDecode(response.body)
    };
  }

  static Future<Map<String, dynamic>> getFilteredTripHistory({
    String? startDate,
    String? endDate,
    String? tripType,
    String? paymentMethod,
    String? status,
  }) async {
    final headers = await _authHeaders();
    final params = <String, String>{};
    if (startDate != null) params['start_date'] = startDate;
    if (endDate != null) params['end_date'] = endDate;
    if (tripType != null) params['trip_type'] = tripType;
    if (paymentMethod != null) params['payment_method'] = paymentMethod;
    if (status != null) params['status'] = status;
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
