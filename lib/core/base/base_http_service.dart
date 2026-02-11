import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

mixin BaseHttpService {
  Future<Map<String, String>> _getHeaders({Map<String, String>? customHeader}) async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    String? token = prefs.getString('auth_token');

    Map<String, String> headers = {
      'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'x-auth-token': token,
      if (token != null && token.isNotEmpty) 'authorization': token,
    };

    if (customHeader != null) {
      headers.addAll(customHeader);
    }

    return headers;
  }

  Future<http.Response?> get({
    required String url,
    Map<String, String>? customHeader,
  }) async {
    try {
      final headers = await _getHeaders(customHeader: customHeader);
      final response = await http.get(
        Uri.parse(url),
        headers: headers,
      );
      return response;
    } catch (e) {
      print('GET Error: $e');
      return null;
    }
  }

  Future<http.Response?> post({
    required String url,
    Map<String, dynamic>? body,
    Map<String, String>? customHeader,
  }) async {
    try {
      final headers = await _getHeaders(customHeader: customHeader);
      final response = await http.post(
        Uri.parse(url),
        headers: headers,
        body: body != null ? jsonEncode(body) : null,
      );
      return response;
    } catch (e) {
      print('POST Error: $e');
      return null;
    }
  }

  Future<http.Response?> put({
    required String url,
    Map<String, dynamic>? body,
    Map<String, String>? customHeader,
  }) async {
    try {
      final headers = await _getHeaders(customHeader: customHeader);
      final response = await http.put(
        Uri.parse(url),
        headers: headers,
        body: body != null ? jsonEncode(body) : null,
      );
      return response;
    } catch (e) {
      print('PUT Error: $e');
      return null;
    }
  }

  Future<http.Response?> delete({
    required String url,
    Map<String, String>? customHeader,
  }) async {
    try {
      final headers = await _getHeaders(customHeader: customHeader);
      final response = await http.delete(
        Uri.parse(url),
        headers: headers,
      );
      return response;
    } catch (e) {
      print('DELETE Error: $e');
      return null;
    }
  }
}
