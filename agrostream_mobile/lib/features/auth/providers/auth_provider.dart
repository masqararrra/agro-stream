import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

class AuthState {
    final bool isAuthenticated;
    final String? token;
    final String? error;

    AuthState({this.isAuthenticated = false, this.token, this.error});
}

class AuthNotifier extends StateNotifier<AuthState> {
    final _storage = FlutterSecureStorage();
    final String baseUrl = "http://127.0.0.1:8000/api/v1/auth";

    AuthNotifier() : super(AuthState()) {
        _loadToken();
    }

    Future<void> _loadToken() async {
        final token = await _storage.read(key: 'jwt_token');
        if (token != null) {
            state = AuthState(isAuthenticated: true, token: token);
        }
    }

    Future<bool> login(String email, String password) async {
        try {
            final response = await http.post(
                Uri.parse('$baseUrl/login'),
                body: {'username': email, 'password': password},
            );

            if (response.statusCode == 200) {
                final data = json.decode(response.body);
                final token = data['access_token'];
                await _storage.write(key: 'jwt_token', value: token);
                state = AuthState(isAuthenticated: true, token: token);
                return true;
            } else {
                state = AuthState(error: "Ошибка входа");
                return false;
            }
        } catch (e) {
            state = AuthState(error: e.toString());
            return false;
        }
    }

    Future<Map<String, dynamic>> register(String email, String password, String name) async {
        try {
            final response = await http.post(
                Uri.parse('$baseUrl/register'),
                headers: {'Content-Type': 'application/json'},
                body: json.encode({'email': email, 'password': password, 'full_name': name}),
            );
            return json.decode(utf8.decode(response.bodyBytes));
        } catch (e) {
            return {"error": e.toString()};
        }
    }

    Future<bool> verify(String email, String code) async {
        try {
            final response = await http.post(
                Uri.parse('$baseUrl/verify'),
                headers: {'Content-Type': 'application/json'},
                body: json.encode({'email': email, 'code': code}),
            );

            if (response.statusCode == 200) {
                final data = json.decode(response.body);
                final token = data['access_token'];
                await _storage.write(key: 'jwt_token', value: token);
                state = AuthState(isAuthenticated: true, token: token);
                return true;
            }
            return false;
        } catch (e) {
            return false;
        }
    }

    Future<void> logout() async {
        await _storage.delete(key: 'jwt_token');
        state = AuthState(isAuthenticated: false);
    }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) => AuthNotifier());
