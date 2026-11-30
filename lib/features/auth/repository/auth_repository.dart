import 'package:dio/dio.dart';
import '../models/user_model.dart';

class AuthRepository {
  final Dio _dio;

  AuthRepository(this._dio);

  Future<Map<String, dynamic>> login(String login, String password) async {
    final response = await _dio.post('/auth/login', data: {
      'login': login,
      'password': password,
    });
    return Map<String, dynamic>.from(response.data);
  }

  Future<UserModel> getMe() async {
    final response = await _dio.get('/auth/me', queryParameters: {
      'relations': 'role',
    });
    return UserModel.fromJson(Map<String, dynamic>.from(response.data['data']));
  }
}
