import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:swapify_mobile/features/transactions/models/transaction.dart';

/// Exception thrown when an API request returns a non-2xx status code.
class ApiException implements Exception {
  const ApiException(this.statusCode, this.message);

  final int statusCode;
  final String message;

  @override
  String toString() => 'ApiException($statusCode): $message';
}

/// Return type for POST action endpoints that return both a status message
/// and the updated transaction object.
typedef TransactionActionResult = ({
  String message,
  Transaction transaction,
});

/// HTTP client for Swapify's Transaction DRF endpoints.
class TransactionService {
  TransactionService({
    http.Client? client,
    this.baseUrl = 'http://10.0.2.2:8000',
  }) : _client = client ?? http.Client();

  final http.Client _client;
  final String baseUrl;

  Uri _uri(String path) => Uri.parse('$baseUrl$path');

  Map<String, String> _authHeaders(String token, {bool jsonBody = false}) => {
        'Accept': 'application/json',
        if (jsonBody) 'Content-Type': 'application/json; charset=UTF-8',
        'Authorization': 'Token $token',
      };

  /// GET /api/transactions/`<transaction_id>`/
  Future<Transaction> getTransaction(
    String transactionId, {
    required String token,
  }) async {
    final response = await _client.get(
      _uri('/api/transactions/$transactionId/'),
      headers: _authHeaders(token),
    );
    _ensureSuccess(response);

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    return Transaction.fromJson(decoded);
  }

  /// PATCH /api/transactions/`<transaction_id>`/update/
  Future<Transaction> updateTransaction(
    String transactionId, {
    required Transaction transaction,
    required bool isRequester,
    required String token,
  }) async {
    final isMeetup = transaction.method == TransactionMethod.meetup;

    final payload = <String, dynamic>{
      'method': isMeetup ? 'Meetup' : 'Delivery',
      if (isMeetup) ...{
        'meetup_date': transaction.meetupDate?.toUtc().toIso8601String(),
        'meetup_location': transaction.meetupLocation,
      } else if (isRequester) ...{
        'requester_courier': transaction.requesterCourier,
        'requester_resi': transaction.requesterResi,
        'requester_delivery_estimate':
            transaction.requesterDeliveryEstimate?.toUtc().toIso8601String(),
      } else ...{
        'owner_courier': transaction.ownerCourier,
        'owner_resi': transaction.ownerResi,
        'owner_delivery_estimate':
            transaction.ownerDeliveryEstimate?.toUtc().toIso8601String(),
      },
    };

    final response = await _client.patch(
      _uri('/api/transactions/$transactionId/update/'),
      headers: _authHeaders(token, jsonBody: true),
      body: jsonEncode(payload),
    );
    _ensureSuccess(response);

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    return Transaction.fromJson(decoded);
  }

  /// POST /api/transactions/`<transaction_id>`/start/
  Future<TransactionActionResult> startTransaction(
    String transactionId, {
    required String token,
  }) =>
      _postAction('/api/transactions/$transactionId/start/', token: token);

  /// POST /api/transactions/`<transaction_id>`/cancel/
  Future<TransactionActionResult> cancelReadyTransaction(
    String transactionId, {
    required String token,
  }) =>
      _postAction('/api/transactions/$transactionId/cancel/', token: token);

  /// POST /api/transactions/`<transaction_id>`/validate-resi/
  Future<TransactionActionResult> validateResi(
    String transactionId, {
    required String token,
  }) =>
      _postAction(
        '/api/transactions/$transactionId/validate-resi/',
        token: token,
      );

  /// POST /api/transactions/`<transaction_id>`/unvalidate-resi/
  Future<TransactionActionResult> unvalidateResi(
    String transactionId, {
    required String token,
  }) =>
      _postAction(
        '/api/transactions/$transactionId/unvalidate-resi/',
        token: token,
      );

  /// POST /api/transactions/`<transaction_id>`/confirm-received/
  Future<TransactionActionResult> confirmReceived(
    String transactionId, {
    required String token,
  }) =>
      _postAction(
        '/api/transactions/$transactionId/confirm-received/',
        token: token,
      );

  Future<TransactionActionResult> _postAction(
    String path, {
    required String token,
  }) async {
    final response = await _client.post(
      _uri(path),
      headers: _authHeaders(token),
    );
    _ensureSuccess(response);

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    return (
      message: decoded['message'] as String? ?? 'Success',
      transaction: Transaction.fromJson(
        decoded['transaction'] as Map<String, dynamic>,
      ),
    );
  }

  void _ensureSuccess(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return;
    }

    var errorMessage = response.body;
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        if (decoded['detail'] is String) {
          errorMessage = decoded['detail'] as String;
        } else if (decoded['error'] is List &&
            (decoded['error'] as List).isNotEmpty) {
          errorMessage = (decoded['error'] as List).join('\n');
        }
      }
    } catch (_) {
      // Keep raw response body if not JSON
    }

    throw ApiException(response.statusCode, errorMessage);
  }
}