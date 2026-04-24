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


  Future<Map<String, dynamic>> login(String email, String password) async {
    try {
      final response = await dio.post(
        "/api/Auth/login",
        data: {
          "email": email,
          "password": password,
        },
      );

      final data = response.data;

      String? token;

      if (data["accessToken"] != null) {
        token = data["accessToken"];
      } else if (data["token"] != null) {
        token = data["token"];
      } else if (data["data"] != null && data["data"]["token"] != null) {
        token = data["data"]["token"];
      }

      if (token != null) {
        await saveToken(token);
      }

      return data;

    } on DioException catch (e) {
      print(e.response?.data);
      throw Exception("Login failed: ${e.response?.data}");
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
      final response = await dio.get("/api/AppUser");
      return response.data;

    } on DioException catch (e) {
      print(e.response?.data);
      throw Exception("Get user failed");
    }
  }


  Future<Map<String, dynamic>> addMedication(Map data) async {
    try {
      final response = await dio.post("/api/Medication", data: data);
      return response.data;

    } catch (e) {
      throw Exception("Add medication failed");
    }
  }


  Future<List<dynamic>> getMedications() async {
    try {
      final response = await dio.get("/api/Medication");

      if (response.data is List) {
        return response.data;
      } else if (response.data["data"] != null) {
        return response.data["data"];
      } else {
        return [];
      }

    } catch (e) {
      throw Exception("Fetch medications failed");
    }
  }

  Future<void> deleteMedication(int id) async {
    try {
      await dio.delete("/api/Medication/$id");
    } catch (e) {
      throw Exception("Delete failed");
    }
  }
}