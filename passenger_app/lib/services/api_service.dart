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

  // 1. User Registration
  static Future<Map<String, dynamic>> register({
    required String username,
    required String phoneNumber,
    required String password,
    required String fullName,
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
          'role': 'passenger',
        }),
      ).timeout(const Duration(seconds: 60));
      final data = jsonDecode(response.body);
      if (response.statusCode == 201 && data['tokens'] != null) {
        await setToken(data['tokens']['access']);
      }
      return {'statusCode': response.statusCode, 'data': data};
    } catch (e) {
      return {'statusCode': 500, 'data': {'error': 'Connection timeout or network error: $e'}};
    }
  }

  // 2. User Login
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
      return {'statusCode': 500, 'data': {'error': 'Connection timeout or network error: $e'}};
    }
  }

  // 3. Bilingual Landmark Search (Amharic & English)
  static Future<List<dynamic>> searchLandmarks(String query) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/gis/landmarks/?search=$query'),
      ).timeout(const Duration(seconds: 60));
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
    } catch (_) {}
    return [];
  }

  // 4. Nearest Landmark Auto-Finder
  static Future<List<dynamic>> getNearestLandmarks(double lat, double lng) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/gis/landmarks/nearest/?lat=$lat&lng=$lng'),
      ).timeout(const Duration(seconds: 60));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['nearest_landmarks'] ?? [];
      }
    } catch (_) {}
    return [];
  }

  // 5. Estimate Route & Fare (Dijkstra Pathfinder)
  static Future<Map<String, dynamic>> estimateFare({
    required double pickupLat,
    required double pickupLng,
    required double dropoffLat,
    required double dropoffLng,
    bool isDelivery = false,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/gis/estimate-fare/'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'pickup_latitude': pickupLat,
          'pickup_longitude': pickupLng,
          'dropoff_latitude': dropoffLat,
          'dropoff_longitude': dropoffLng,
          'is_delivery': isDelivery,
        }),
      ).timeout(const Duration(seconds: 60));
      return jsonDecode(response.body);
    } catch (e) {
      return {'error': 'Connection timeout: $e'};
    }
  }

  // 6. Request Trip
  static Future<Map<String, dynamic>> requestTrip({
    required String tripType,
    required String pickupLandmark,
    required String dropoffLandmark,
    required double pickupLat,
    required double pickupLng,
    required double dropoffLat,
    required double dropoffLng,
    String? recipientName,
    String? recipientPhone,
  }) async {
    try {
      final token = await getToken();
      final response = await http.post(
        Uri.parse('$baseUrl/trips/request/'),
        headers: {
          'Content-Type': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'trip_type': tripType,
          'pickup_landmark_name': pickupLandmark,
          'dropoff_landmark_name': dropoffLandmark,
          'pickup_latitude': pickupLat,
          'pickup_longitude': pickupLng,
          'dropoff_latitude': dropoffLat,
          'dropoff_longitude': dropoffLng,
          if (recipientName != null) 'recipient_name': recipientName,
          if (recipientPhone != null) 'recipient_phone': recipientPhone,
        }),
      ).timeout(const Duration(seconds: 60));
      return {'statusCode': response.statusCode, 'data': jsonDecode(response.body)};
    } catch (e) {
      return {'statusCode': 500, 'data': {'error': 'Connection timeout: $e'}};
    }
  }

  // 7. Get User Trip History
  static Future<List<dynamic>> getTripHistory() async {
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

  // 8. Generate Digital Receipt
  static Future<Map<String, dynamic>> getTripReceipt(String tripId) async {
    try {
      final token = await getToken();
      final response = await http.get(
        Uri.parse('$baseUrl/trips/$tripId/receipt/'),
        headers: {
          if (token != null) 'Authorization': 'Bearer $token',
        },
      ).timeout(const Duration(seconds: 60));
      return jsonDecode(response.body);
    } catch (e) {
      return {'error': 'Connection timeout: $e'};
    }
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

  // 10. Submit Star Rating
  static Future<Map<String, dynamic>> submitRating(String tripId, int score, String comment) async {
    try {
      final token = await getToken();
      final response = await http.post(
        Uri.parse('$baseUrl/trips/$tripId/rate/'),
        headers: {
          'Content-Type': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'score': score, 'comment': comment}),
      ).timeout(const Duration(seconds: 60));
      return {'statusCode': response.statusCode, 'data': jsonDecode(response.body)};
    } catch (e) {
      return {'statusCode': 500, 'data': {'error': 'Connection timeout: $e'}};
    }
  }
}
