import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../../../server.dart';
import '../../chat/data/chat_model.dart';
import '../../deals/data/deal_model.dart';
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
    final response = await _send(http.Request('GET', Uri.parse('$baseUrl/products')));
    return [for (final json in jsonDecode(response.body) as List) Product.fromJson(json)];
  }

  Future<void> addProduct({
    required String name,
    required num price,
    required String condition,
    required List<Uint8List> photos,
    required String description,
    String? size,
    num? originalPrice,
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
    // Photos can take a while on a slow connection.
    await _send(request, limit: const Duration(minutes: 2));
  }

  Future<void> removeProduct(String id) =>
      _send(http.Request('DELETE', Uri.parse('$baseUrl/products/$id')));

  Future<Deals> fetchDeals() async =>
      Deals.fromJson(jsonDecode((await _send(http.Request('GET', Uri.parse('$baseUrl/deals')))).body));

  Future<void> requestItem(String id) =>
      _send(http.Request('POST', Uri.parse('$baseUrl/products/$id/request')));

  /// Also gives up the item if it was already reserved.
  Future<void> cancelRequest(String id) =>
      _send(http.Request('DELETE', Uri.parse('$baseUrl/products/$id/request')));

  /// Declining an accepted request puts the item back on sale.
  Future<void> answerRequest(String id, String requestId, {required bool accept}) => _send(
        http.Request('POST', Uri.parse('$baseUrl/products/$id/requests/$requestId/${accept ? 'accept' : 'decline'}')),
      );

  Future<void> markAsSold(String id) => _send(http.Request('POST', Uri.parse('$baseUrl/products/$id/sold')));

  Future<void> setSaved(String id, bool saved) =>
      _send(http.Request(saved ? 'PUT' : 'DELETE', Uri.parse('$baseUrl/saved/$id')));

  /// Messages newer than the one with id [after]. The server then counts them as read.
  Future<ChatUpdate> fetchChat(String dealId, {required int after}) async => ChatUpdate.fromJson(
        jsonDecode((await _send(http.Request('GET', Uri.parse('$baseUrl/chats/$dealId?after=$after')))).body),
      );

  Future<void> sendMessage(String dealId, String text) => _post('chats/$dealId', {'text': text});

  /// The server adds a copy of the chat.
  Future<void> reportPerson(String dealId, String reason) => _post('chats/$dealId/report', {'reason': reason});

  Future<void> blockPerson(String dealId) => _post('chats/$dealId/block', {});

  Future<void> _post(String path, Map<String, String> body) => _send(
        http.Request('POST', Uri.parse('$baseUrl/$path'))
          ..headers['Content-Type'] = 'application/json'
          ..body = jsonEncode(body),
      );

  /// Sends [request] as the logged-in user. Gives up after [limit], as a lost connection may never report an error.
  Future<http.Response> _send(http.BaseRequest request, {Duration limit = const Duration(seconds: 20)}) async {
    final token = (await SharedPreferences.getInstance()).getString('jwt_token');
    request.headers['Authorization'] = 'Bearer $token';

    final http.Response response;
    try {
      response = await request.send().then(http.Response.fromStream).timeout(
            limit,
            onTimeout: () => throw http.ClientException('No answer'),
          );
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
