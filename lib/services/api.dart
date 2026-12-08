
import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

class ApiService {
  static const String baseUrl =
      'https://menko-backend-5l1iwar7g-lindas-projects-e8023284.vercel.app/api/v1';

  static Map<String, dynamic> _handleResponse(
    http.Response response,
  ) {
    dynamic decoded;

    try {
      decoded = jsonDecode(response.body);
    } catch (_) {
      throw Exception('Respons server tidak valid.');
    }

    if (decoded is! Map<String, dynamic>) {
      throw Exception('Format respons server tidak sesuai.');
    }

    if (response.statusCode >= 200 &&
        response.statusCode < 300) {
      if (decoded['success'] == false) {
        throw Exception(
          decoded['message'] ?? 'Permintaan gagal.',
        );
      }

      return decoded;
    }

    throw Exception(
      decoded['message'] ?? 'Terjadi kesalahan pada server.',
    );
  }

  // GET DATA
  static Future<Map<String, dynamic>> get(
    String endpoint,
  ) async {
    final url = Uri.parse('$baseUrl$endpoint');

    late http.Response response;

    try {
      response = await http.get(
        url,
        headers: {
          'Accept': 'application/json',
        },
      ).timeout(const Duration(seconds: 20));
    } on TimeoutException {
      throw Exception('Koneksi ke server terlalu lama.');
    } catch (e) {
      throw Exception('Gagal menghubungkan ke server: $e');
    }

    return _handleResponse(response);
  }

  // POST DATA
  static Future<Map<String, dynamic>> post(
    String endpoint,
    Map<String, dynamic> body,
  ) async {
    final url = Uri.parse('$baseUrl$endpoint');

    late http.Response response;

    try {
      response = await http.post(
        url,
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
        body: jsonEncode(body),
      ).timeout(const Duration(seconds: 30));
    } on TimeoutException {
      throw Exception('Permintaan ke server terlalu lama.');
    } catch (e) {
      throw Exception('Gagal menghubungkan ke server: $e');
    }

    return _handleResponse(response);
  }

  // TRACK ORDER CUSTOMER TANPA LOGIN
  static Future<Map<String, dynamic>> trackOrder(
    String orderCode,
  ) async {
    final encodedOrderCode = Uri.encodeComponent(orderCode);

    return await get('/orders/track/$encodedOrderCode');
  }
}
