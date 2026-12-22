import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../../../server.dart';
import 'product_model.dart';

/// A failed request, with a message that can be shown to the user.
class ApiException implements Exception {
  final String message;
  const ApiException(this.message);

  @override
  String toString() => message;
}

class ProductRemoteDataSource {
  final String baseUrl = '$serverUrl/api';

  /// Called when the server no longer accepts the saved login.
  void Function()? onLoginExpired;

  Future<List<Product>> fetchProducts() async {
    final response = await http.get(Uri.parse('$baseUrl/products'));

    if (response.statusCode == 200) {
      return _products(response);
    } else {
      throw Exception('Failed to load products. Status: ${response.statusCode}');
    }
  }

  Future<void> addProduct({
    required String name,
    required int price,
    required String condition,
    required List<Uint8List> photos,
    required String description,
    String? size,
    int? originalPrice,
  }) async {
    final request = http.MultipartRequest('POST', Uri.parse('$baseUrl/products'))
      ..fields.addAll({
        'name': name,
        'price': '$price',
        'condition': condition,
        'description': description,
        if (size != null) 'size': size,
        if (originalPrice != null) 'original_price': '$originalPrice',
      })
      ..files.addAll([
        for (final photo in photos) http.MultipartFile.fromBytes('photos', photo, filename: 'photo'),
      ]);
    await _send(request);
  }

  Future<void> removeProduct(String id) =>
      _send(http.Request('DELETE', Uri.parse('$baseUrl/products/$id')));

  Future<List<Product>> fetchSaved() async =>
      _products(await _send(http.Request('GET', Uri.parse('$baseUrl/saved'))));

  Future<void> setSaved(String id, bool saved) =>
      _send(http.Request(saved ? 'PUT' : 'DELETE', Uri.parse('$baseUrl/saved/$id')));

  List<Product> _products(http.Response response) =>
      [for (final json in jsonDecode(response.body) as List) Product.fromJson(json)];

  /// Sends [request] as the logged-in user.
  Future<http.Response> _send(http.BaseRequest request) async {
    final token = (await SharedPreferences.getInstance()).getString('jwt_token');
    request.headers['Authorization'] = 'Bearer $token';

    final http.Response response;
    try {
      response = await http.Response.fromStream(await request.send());
    } on http.ClientException {
      throw const ApiException('Could not reach Revalue. Check your connection and try again.');
    }

    if (response.statusCode == 401) {
      onLoginExpired?.call();
      throw const ApiException('Please log in again');
    }
    if (response.statusCode >= 300) throw ApiException(_reason(response));
    return response;
  }

  /// The server's own explanation, if it gave a readable one.
  String _reason(http.Response response) {
    try {
      if (jsonDecode(response.body) case {'detail': final String detail}) return detail;
    } on FormatException {
      // Not JSON, for example a server crash.
    }
    return 'Something went wrong. Try again.';
  }
}
