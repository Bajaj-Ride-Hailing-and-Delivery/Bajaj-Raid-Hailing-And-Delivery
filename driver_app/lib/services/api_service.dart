import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  // Live Cloud Backend URL on Render.com connected to Neon.tech PostgreSQL
  static const String baseUrl = 'https://bajaj-raid-hailing-and-delivery.onrender.com/api';

  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('jwt_access_token');
  }

  static Future<void> setToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('jwt_access_token', token);
  }

  // 1. Driver Registration
  static Future<Map<String, dynamic>> registerDriver({
    required String username,
    required String phoneNumber,
    required String password,
    required String fullName,
    required String licenseNumber,
    required String kebeleIdNumber,
    required String vehiclePlate,
    required String bajajModel,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth/register/'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'username': username,
          'phone_number': phoneNumber,
          'password': password,
          'full_name': fullName,
          'role': 'driver',
          'license_number': licenseNumber,
          'kebele_id_number': kebeleIdNumber,
          'vehicle_plate': vehiclePlate,
          'bajaj_model': bajajModel,
        }),
      ).timeout(const Duration(seconds: 60));
      final data = jsonDecode(response.body);
      if (response.statusCode == 201 && data['tokens'] != null) {
        await setToken(data['tokens']['access']);
      }
      return {'statusCode': response.statusCode, 'data': data};
    } catch (e) {
      return {'statusCode': 500, 'data': {'error': 'Connection timeout: $e'}};
    }
  }

  // 2. Driver Login
  static Future<Map<String, dynamic>> login(String username, String password) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth/login/'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'username': username, 'password': password}),
      ).timeout(const Duration(seconds: 60));
      final data = jsonDecode(response.body);
      if (response.statusCode == 200 && data['tokens'] != null) {
        await setToken(data['tokens']['access']);
      }
      return {'statusCode': response.statusCode, 'data': data};
    } catch (e) {
      return {'statusCode': 500, 'data': {'error': 'Connection timeout: $e'}};
    }
  }

  // 3. Update Driver Live GPS Location & Online State
  static Future<bool> updateLocation(double lat, double lng, bool isOnline) async {
    try {
      final token = await getToken();
      final response = await http.post(
        Uri.parse('$baseUrl/auth/driver/update-location/'),
        headers: {
          'Content-Type': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'latitude': lat,
          'longitude': lng,
          'is_online': isOnline,
        }),
      ).timeout(const Duration(seconds: 60));
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  // 4. Get Available Trips Feed
  static Future<List<dynamic>> getAvailableTrips() async {
    try {
      final token = await getToken();
      final response = await http.get(
        Uri.parse('$baseUrl/trips/available/'),
        headers: {
          if (token != null) 'Authorization': 'Bearer $token',
        },
      ).timeout(const Duration(seconds: 60));
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
    } catch (_) {}
    return [];
  }

  // 5. Accept Trip
  static Future<Map<String, dynamic>> acceptTrip(String tripId) async {
    try {
      final token = await getToken();
      final response = await http.post(
        Uri.parse('$baseUrl/trips/$tripId/accept/'),
        headers: {
          if (token != null) 'Authorization': 'Bearer $token',
        },
      ).timeout(const Duration(seconds: 60));
      return {'statusCode': response.statusCode, 'data': jsonDecode(response.body)};
    } catch (e) {
      return {'statusCode': 500, 'data': {'error': 'Connection timeout: $e'}};
    }
  }

  // 6. Update Trip Status (arrived, started)
  static Future<Map<String, dynamic>> updateTripStatus(String tripId, String status) async {
    try {
      final token = await getToken();
      final response = await http.post(
        Uri.parse('$baseUrl/trips/$tripId/status/'),
        headers: {
          'Content-Type': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'status': status}),
      ).timeout(const Duration(seconds: 60));
      return {'statusCode': response.statusCode, 'data': jsonDecode(response.body)};
    } catch (e) {
      return {'statusCode': 500, 'data': {'error': 'Connection timeout: $e'}};
    }
  }

  // 7. Verify Delivery OTP (4-digit PIN)
  static Future<Map<String, dynamic>> verifyDeliveryOtp(String tripId, String code) async {
    try {
      final token = await getToken();
      final response = await http.post(
        Uri.parse('$baseUrl/trips/$tripId/verify-otp/'),
        headers: {
          'Content-Type': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'delivery_code': code}),
      ).timeout(const Duration(seconds: 60));
      return {'statusCode': response.statusCode, 'data': jsonDecode(response.body)};
    } catch (e) {
      return {'statusCode': 500, 'data': {'error': 'Connection timeout: $e'}};
    }
  }

  // 8. Get Driver Trip History
  static Future<List<dynamic>> getDriverHistory() async {
    try {
      final token = await getToken();
      final response = await http.get(
        Uri.parse('$baseUrl/trips/history/'),
        headers: {
          if (token != null) 'Authorization': 'Bearer $token',
        },
      ).timeout(const Duration(seconds: 60));
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
    } catch (_) {}
    return [];
  }

  // 9. Trigger SOS Emergency Panic Button
  static Future<Map<String, dynamic>> triggerSos(String tripId, double lat, double lng) async {
    try {
      final token = await getToken();
      final response = await http.post(
        Uri.parse('$baseUrl/trips/$tripId/sos/'),
        headers: {
          'Content-Type': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'latitude': lat, 'longitude': lng}),
      ).timeout(const Duration(seconds: 60));
      return {'statusCode': response.statusCode, 'data': jsonDecode(response.body)};
    } catch (e) {
      return {'statusCode': 500, 'data': {'error': 'Connection timeout: $e'}};
    }
  }
}
