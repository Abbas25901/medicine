import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  late Dio dio;

  final String baseUrl =
      "http://hassanhadi-001-site1.ltempurl.com";

  ApiService() {
    dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        headers: {
          "Content-Type": "application/json",
        },
      ),
    );

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final prefs = await SharedPreferences.getInstance();
          final token = prefs.getString("token");

          if (token != null) {
            options.headers["Authorization"] = "Bearer $token";
          }

          return handler.next(options);
        },
      ),
    );
  }


  Future<void> saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString("token", token);
  }

  Future<String?> getStoredToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString("token");
  }

  Future<String?> getCurrentUserId() async {
    final token = await getStoredToken();
    if (token == null || token.isEmpty) {
      return null;
    }

    try {
      final parts = token.split('.');
      if (parts.length < 2) {
        return null;
      }

      final payload = base64Url.normalize(parts[1]);
      final decoded = utf8.decode(base64Url.decode(payload));
      final data = jsonDecode(decoded);

      if (data is Map<String, dynamic>) {
        final userId = data['userId'] ?? data['sub'];
        return userId?.toString();
      }
    } catch (_) {
      return null;
    }

    return null;
  }

  Future<String?> getCurrentUserRole() async {
    final token = await getStoredToken();
    if (token == null || token.isEmpty) {
      return null;
    }

    try {
      final parts = token.split('.');
      if (parts.length < 2) {
        return null;
      }

      final payload = base64Url.normalize(parts[1]);
      final decoded = utf8.decode(base64Url.decode(payload));
      final data = jsonDecode(decoded);

      if (data is Map<String, dynamic>) {
        for (final entry in data.entries) {
          final key = entry.key.toString().toLowerCase();
          if (key.contains('role')) {
            final value = entry.value?.toString();
            if (value == null) {
              return null;
            }

            final normalized = value.contains('/')
                ? value.split('/').last
                : value;
            switch (normalized.toLowerCase()) {
              case '1':
              case 'admin':
                return 'Admin';
              case '2':
              case 'doctor':
                return 'Doctor';
              case '3':
              case 'patient':
                return 'Patient';
              case '4':
              case 'caregiver':
                return 'Caregiver';
            }

            return normalized;
          }
        }
      }
    } catch (_) {
      return null;
    }

    return null;
  }

  Map<String, dynamic> _normalizeMap(dynamic value) {
    if (value is Map<String, dynamic>) {
      return Map<String, dynamic>.from(value);
    }

    if (value is Map) {
      return Map<String, dynamic>.from(value as Map);
    }

    return {"data": value};
  }

  dynamic _readCaseInsensitive(Map<String, dynamic> map, String key) {
    if (map.containsKey(key)) {
      return map[key];
    }

    final lowerKey = key.toLowerCase();
    for (final entry in map.entries) {
      if (entry.key.toString().toLowerCase() == lowerKey) {
        return entry.value;
      }
    }

    return null;
  }

  List<dynamic> _extractList(dynamic value) {
    if (value is List) {
      return value;
    }

    if (value is Map) {
      final map = Map<String, dynamic>.from(value as Map);
      final items = map['items'] ?? map['Items'] ?? map['data'] ?? map['Data'];
      if (items is List) {
        return items;
      }
    }

    return [];
  }

  Future<bool> canManageUsers() async {
    final role = (await getCurrentUserRole())?.toLowerCase();
    return role == 'doctor' || role == 'admin';
  }

  Future<bool> canCreateMedicationData() async {
    return canManageUsers();
  }

  Future<void> _ensureCanCreateData() async {
    final allowed = await canCreateMedicationData();
    if (!allowed) {
      throw Exception("Patients cannot create medications or schedules");
    }
  }

  String? _extractTokenFromResponse(Map<String, dynamic> data) {
    final nestedData = _readCaseInsensitive(data, 'data') is Map<String, dynamic>
        ? _readCaseInsensitive(data, 'data') as Map<String, dynamic>
        : null;

    final token = _readCaseInsensitive(data, 'accessToken') ??
        _readCaseInsensitive(data, 'token') ??
        _readCaseInsensitive(data, 'Token') ??
        _readCaseInsensitive(data, 'AccessToken') ??
        (nestedData == null ? null : _readCaseInsensitive(nestedData, 'token')) ??
        (nestedData == null ? null : _readCaseInsensitive(nestedData, 'Token')) ??
        (nestedData == null ? null : _readCaseInsensitive(nestedData, 'accessToken')) ??
        (nestedData == null ? null : _readCaseInsensitive(nestedData, 'AccessToken'));

    return token?.toString();
  }

  Map<String, dynamic> _normalizeAuthResponse(Map<String, dynamic> data) {
    final normalized = Map<String, dynamic>.from(data);
    final token = _extractTokenFromResponse(normalized);
    if (token != null && token.isNotEmpty) {
      normalized['token'] = token;
      normalized['Token'] = token;
      normalized['accessToken'] = token;
      normalized['AccessToken'] = token;
    }
    return normalized;
  }

  Future<Map<String, dynamic>?> _getJson(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    final response = await dio.get(
      path,
      queryParameters: queryParameters,
    );

    return _normalizeMap(response.data);
  }

  Future<List<dynamic>> _getList(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    final response = await dio.get(
      path,
      queryParameters: queryParameters,
    );

    return _extractList(response.data);
  }


  Future<Map<String, dynamic>> login(String email, String password) async {
    try {
      final response = await dio.post(
        "/api/Auth/login",
        data: {
          "email": email,
          "password": password,
        },
      );

      final Map<String, dynamic> data = _normalizeMap(response.data);
      final normalized = _normalizeAuthResponse(data);
      final token = normalized['token']?.toString();

      if (token != null && token.isNotEmpty) {
        await saveToken(token);
      }

      print('LOGIN RESPONSE: ${response.data}');
      print('LOGIN TOKEN: $token');
      return normalized;

    } on DioException catch (e) {
      final status = e.response?.statusCode;
      final body = e.response?.data;
      final type = e.type;
      final error = e.error;
      print("LOGIN ERROR STATUS: $status");
      print("LOGIN ERROR TYPE: $type");
      print("LOGIN ERROR MESSAGE: ${e.message}");
      print("LOGIN ERROR RAW: $error");
      print("LOGIN ERROR BODY: $body");
      throw Exception("Login failed: status=$status type=$type body=$body");
    }
  }


  Future<Map<String, dynamic>> register(Map<String, dynamic> data) async {
    try {
      final response = await dio.post(
        "/api/AppUser",
        data: data,
      );

      return response.data;

    } on DioException catch (e) {
      print(e.response?.data);
      throw Exception("Register failed: ${e.response?.data}");
    }
  }


  Future<Map<String, dynamic>> getUserProfile() async {
    try {
      final userId = await getCurrentUserId();
      if (userId == null) {
        return {};
      }

      return await _getJson("/api/AppUser/$userId") ?? {};

    } on DioException catch (e) {
      print(e.response?.data);
      throw Exception("Get user failed");
    }
  }


  Future<Map<String, dynamic>> addMedication(Map data) async {
    try {
      await _ensureCanCreateData();

      final payload = Map<String, dynamic>.from(data);
      final userId = await getCurrentUserId();
      if (userId != null && payload["userId"] == null && payload["UserId"] == null && payload["AppUserId"] == null) {
        payload["userId"] = userId;
      }

      final response = await dio.post("/api/Medication", data: payload);
      return _normalizeMap(response.data);

    } catch (e) {
      throw Exception("Add medication failed");
    }
  }


  Future<List<dynamic>> getMedications({String? userId}) async {
    try {
      final resolvedUserId = userId ?? await getCurrentUserId();
      return await _getList(
        "/api/Medication",
        queryParameters: {
          if (resolvedUserId != null) "UserId": resolvedUserId,
          "PageNumber": 1,
          "PageSize": 100,
        },
      );

    } catch (e) {
      throw Exception("Fetch medications failed");
    }
  }

  Future<List<dynamic>> getUsers() async {
    try {
      return await _getList(
        "/api/AppUser",
        queryParameters: {
          "PageNumber": 1,
          "PageSize": 100,
        },
      );
    } catch (e) {
      throw Exception("Fetch users failed");
    }
  }

  Future<void> deleteMedication(int id) async {
    try {
      await dio.delete("/api/Medication/$id");
    } catch (e) {
      throw Exception("Delete failed");
    }
  }

  Future<List<dynamic>> getSchedules() async {
    try {
      return await _getList(
        "/api/MedicationSchedule",
        queryParameters: {
          "PageNumber": 1,
          "PageSize": 100,
        },
      );
    } catch (e) {
      throw Exception("Fetch schedules failed");
    }
  }

  Future<Map<String, dynamic>> addSchedule(Map<String, dynamic> data) async {
    try {
      await _ensureCanCreateData();

      final response = await dio.post("/api/MedicationSchedule", data: data);
      return _normalizeMap(response.data);
    } catch (e) {
      throw Exception("Add schedule failed");
    }
  }

  Future<Map<String, dynamic>> addScheduleTime(
    String scheduleId,
    Map<String, dynamic> data,
  ) async {
    try {
      await _ensureCanCreateData();

      final response = await dio.post(
        "/api/MedicationSchedule/$scheduleId/times",
        data: data,
      );
      return _normalizeMap(response.data);
    } catch (e) {
      throw Exception("Add schedule time failed");
    }
  }

  Future<List<dynamic>> getIntakeLogs() async {
    try {
      final userId = await getCurrentUserId();
      return await _getList(
        "/api/IntakeLog",
        queryParameters: {
          if (userId != null) "UserId": userId,
          "PageNumber": 1,
          "PageSize": 100,
        },
      );
    } catch (e) {
      throw Exception("Fetch logs failed");
    }
  }

  Future<Map<String, dynamic>?> getNotificationSettings() async {
    try {
      final userId = await getCurrentUserId();
      if (userId == null) {
        return null;
      }

      return await _getJson("/api/NotificationSettings/user/$userId");
    } catch (e) {
      return null;
    }
  }

  Future<Map<String, dynamic>> saveNotificationSettings(
    Map<String, dynamic> data,
  ) async {
    try {
      final userId = await getCurrentUserId();
      if (userId == null) {
        throw Exception("Missing user id");
      }

      final existing = await getNotificationSettings();
      final payload = Map<String, dynamic>.from(data);
      payload["appUserId"] = userId;

      final response = existing == null
          ? await dio.post("/api/NotificationSettings", data: payload)
          : await dio.put("/api/NotificationSettings/user/$userId", data: payload);

      return _normalizeMap(response.data);
    } catch (e) {
      throw Exception("Save notification settings failed");
    }
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove("token");
  }
}
