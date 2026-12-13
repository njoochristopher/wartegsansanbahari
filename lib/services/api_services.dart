import 'dart:convert';
import 'dart:async';

import 'package:http/http.dart' as http;

import '../models/bahanbaku.dart';
import '../models/login.dart';
import '../models/transaksi.dart';

class ApiService {
  // Use 10.0.2.2 instead of 127.0.0.1 on the Android emulator.
  static const String baseUrl = 'http://127.0.0.1:8000';
  static const String loginPath = '/login';
  static const String bahanBakuPath = '/bahan-baku';
  static const String transaksiPath = '/transaksi';
  static const Duration timeout = Duration(seconds: 15);

  ApiService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<UserModel> login(UserModel user) async {
    try {
      final response = await _client
          .post(
            Uri.parse('$baseUrl$loginPath'),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode(user.toJson()),
          )
          .timeout(timeout);

      final Map<String, dynamic> body = _decodeResponse(response);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        if (body['success'] == false) {
          throw Exception(_messageFromBody(body, 'Login gagal'));
        }
        return UserModel.fromJson(body);
      }

      throw Exception(
        _messageFromBody(
          body,
          'Login gagal (HTTP ${response.statusCode})',
        ),
      );
    } on http.ClientException catch (error) {
      throw Exception('Tidak dapat terhubung ke server: ${error.message}');
    } on TimeoutException {
      throw Exception('Server tidak merespons dalam 15 detik');
    } on FormatException {
      throw Exception('Respons server tidak valid');
    }
  }

  Future<UserModel> loginWithCredentials({
    required String email,
    required String password,
  }) {
    return login(UserModel(email: email, password: password));
  }

  Future<List<BahanBakuModel>> getBahanBaku({String? token}) async {
    final body = await _request('GET', bahanBakuPath, token: token);
    return _listFromBody(body)
        .map(BahanBakuModel.fromJson)
        .toList(growable: false);
  }

  Future<BahanBakuModel> createBahanBaku(
    BahanBakuModel item, {
    String? token,
  }) async {
    final body = await _request(
      'POST',
      bahanBakuPath,
      token: token,
      payload: item.toJson(),
    );
    return BahanBakuModel.fromJson(_objectFromBody(body));
  }

  Future<BahanBakuModel> updateBahanBaku(
    BahanBakuModel item, {
    String? token,
  }) async {
    final body = await _request(
      'PUT',
      '$bahanBakuPath/${Uri.encodeComponent(item.id)}',
      token: token,
      payload: item.toJson(),
    );
    return BahanBakuModel.fromJson(_objectFromBody(body));
  }

  Future<void> deleteBahanBaku(String id, {String? token}) async {
    await _request(
      'DELETE',
      '$bahanBakuPath/${Uri.encodeComponent(id)}',
      token: token,
    );
  }

  Future<List<TransaksiModel>> getTransaksi({String? token}) async {
    final body = await _request('GET', transaksiPath, token: token);
    return _listFromBody(body)
        .map(TransaksiModel.fromJson)
        .toList(growable: false);
  }

  Future<TransaksiModel> createTransaksi(
    TransaksiModel transaksi, {
    String? token,
  }) async {
    final body = await _request(
      'POST',
      transaksiPath,
      token: token,
      payload: transaksi.toJson(),
    );
    return TransaksiModel.fromJson(_objectFromBody(body));
  }

  Future<TransaksiModel> updateTransaksi(
    TransaksiModel transaksi, {
    String? token,
  }) async {
    final body = await _request(
      'PUT',
      '$transaksiPath/${Uri.encodeComponent(transaksi.id)}',
      token: token,
      payload: transaksi.toJson(),
    );
    return TransaksiModel.fromJson(_objectFromBody(body));
  }

  Future<void> deleteTransaksi(String id, {String? token}) async {
    await _request(
      'DELETE',
      '$transaksiPath/${Uri.encodeComponent(id)}',
      token: token,
    );
  }

  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    String? token,
    Map<String, dynamic>? payload,
  }) async {
    try {
      final request = http.Request(method, Uri.parse('$baseUrl$path'))
        ..headers.addAll({
          'Accept': 'application/json',
          if (payload != null) 'Content-Type': 'application/json',
          if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
        });
      if (payload != null) request.body = jsonEncode(payload);

      final streamed = await _client.send(request).timeout(timeout);
      final response = await http.Response.fromStream(streamed);
      final body = _decodeResponse(response);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception(
          _messageFromBody(
            body,
            'Permintaan gagal (HTTP ${response.statusCode})',
          ),
        );
      }
      if (body['success'] == false) {
        throw Exception(_messageFromBody(body, 'Permintaan gagal'));
      }
      return body;
    } on http.ClientException catch (error) {
      throw Exception('Tidak dapat terhubung ke server: ${error.message}');
    } on TimeoutException {
      throw Exception('Server tidak merespons dalam 15 detik');
    } on FormatException {
      throw Exception('Respons server tidak valid');
    }
  }

  Map<String, dynamic> _decodeResponse(http.Response response) {
    if (response.body.isEmpty) return {};

    final decoded = jsonDecode(response.body);
    if (decoded is Map) {
      return Map<String, dynamic>.from(decoded);
    }
    if (decoded is List) return {'data': decoded};
    throw const FormatException('Respons API harus berupa JSON object atau array');
  }

  List<Map<String, dynamic>> _listFromBody(Map<String, dynamic> body) {
    final value = body['data'] ?? body['items'] ?? body['results'];
    if (value is List) {
      return value
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList(growable: false);
    }
    if (body.isEmpty) return [];
    throw const FormatException('Daftar data tidak ditemukan pada respons API');
  }

  Map<String, dynamic> _objectFromBody(Map<String, dynamic> body) {
    final value = body['data'] ?? body['item'] ?? body;
    if (value is Map) return Map<String, dynamic>.from(value);
    if (body.isEmpty) return {};
    throw const FormatException('Objek data tidak ditemukan pada respons API');
  }

  String _messageFromBody(Map<String, dynamic> body, String fallback) {
    final message = body['message'] ?? body['detail'] ?? body['error'];
    if (message is String && message.trim().isNotEmpty) {
      return message.trim();
    }
    return fallback;
  }
}