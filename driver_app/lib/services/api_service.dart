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
    );
    final data = jsonDecode(response.body);
    if (response.statusCode == 201 && data['tokens'] != null) {
      await setToken(data['tokens']['access']);
    }
    return {'statusCode': response.statusCode, 'data': data};
  }

  // 2. Driver Login
  static Future<Map<String, dynamic>> login(String username, String password) async {
    final response = await http.post(
      Uri.parse('$baseUrl/auth/login/'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'username': username, 'password': password}),
    );
    final data = jsonDecode(response.body);
    if (response.statusCode == 200 && data['tokens'] != null) {
      await setToken(data['tokens']['access']);
    }
    return {'statusCode': response.statusCode, 'data': data};
  }

  // 3. Update Driver Live GPS Location & Online State
  static Future<bool> updateLocation(double lat, double lng, bool isOnline) async {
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
    );
    return response.statusCode == 200;
  }

  // 4. Get Available Trips Feed
  static Future<List<dynamic>> getAvailableTrips() async {
    final token = await getToken();
    final response = await http.get(
      Uri.parse('$baseUrl/trips/available/'),
      headers: {
        if (token != null) 'Authorization': 'Bearer $token',
      },
    );
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }
    return [];
  }

  // 5. Accept Trip
  static Future<Map<String, dynamic>> acceptTrip(String tripId) async {
    final token = await getToken();
    final response = await http.post(
      Uri.parse('$baseUrl/trips/$tripId/accept/'),
      headers: {
        if (token != null) 'Authorization': 'Bearer $token',
      },
    );
    return {'statusCode': response.statusCode, 'data': jsonDecode(response.body)};
  }

  // 6. Update Trip Status (arrived, started)
  static Future<Map<String, dynamic>> updateTripStatus(String tripId, String status) async {
    final token = await getToken();
    final response = await http.post(
      Uri.parse('$baseUrl/trips/$tripId/status/'),
      headers: {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      },
      body: jsonEncode({'status': status}),
    );
    return {'statusCode': response.statusCode, 'data': jsonDecode(response.body)};
  }

  // 7. Verify Delivery OTP (4-digit PIN)
  static Future<Map<String, dynamic>> verifyDeliveryOtp(String tripId, String code) async {
    final token = await getToken();
    final response = await http.post(
      Uri.parse('$baseUrl/trips/$tripId/verify-otp/'),
      headers: {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      },
      body: jsonEncode({'delivery_code': code}),
    );
    return {'statusCode': response.statusCode, 'data': jsonDecode(response.body)};
  }

  // 8. Get Driver Trip History
  static Future<List<dynamic>> getDriverHistory() async {
    final token = await getToken();
    final response = await http.get(
      Uri.parse('$baseUrl/trips/history/'),
      headers: {
        if (token != null) 'Authorization': 'Bearer $token',
      },
    );
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }
    return [];
  }

  // 9. Trigger SOS Emergency Panic Button
  static Future<Map<String, dynamic>> triggerSos(String tripId, double lat, double lng) async {
    final token = await getToken();
    final response = await http.post(
      Uri.parse('$baseUrl/trips/$tripId/sos/'),
      headers: {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      },
      body: jsonEncode({'latitude': lat, 'longitude': lng}),
    );
    return {'statusCode': response.statusCode, 'data': jsonDecode(response.body)};
  }
}
