import 'package:swapify_mobile/core/api/api_client.dart';
import 'package:swapify_mobile/features/transactions/models/transaction.dart';

export 'package:swapify_mobile/core/api/api_client.dart' show ApiException;

/// Return type for POST action endpoints that return both a status message
/// and the updated transaction object.
typedef TransactionActionResult = ({String message, Transaction transaction});

/// Client for Swapify's Transaction DRF endpoints using the shared [ApiClient].
class TransactionService {
  TransactionService(this._api);

  final ApiClient _api;

  /// GET /api/v1/transaction/`<transaction_id>`/
  Future<Transaction> getTransaction(String transactionId) async {
    final decoded = await _api.request('GET', 'transaction/$transactionId/');
    final payload = decoded['transaction'] is Map<String, dynamic>
        ? decoded['transaction'] as Map<String, dynamic>
        : decoded;
    return Transaction.fromJson(payload);
  }

  /// PATCH /api/v1/transaction/`<transaction_id>`/update/
  Future<Transaction> updateTransaction(
    String transactionId, {
    required Transaction transaction,
    required bool isRequester,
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
        'requester_delivery_estimate': transaction.requesterDeliveryEstimate
            ?.toUtc()
            .toIso8601String(),
      } else ...{
        'owner_courier': transaction.ownerCourier,
        'owner_resi': transaction.ownerResi,
        'owner_delivery_estimate': transaction.ownerDeliveryEstimate
            ?.toUtc()
            .toIso8601String(),
      },
    };

    final decoded = await _api.request(
      'PATCH',
      'transaction/$transactionId/update/',
      data: payload,
    );
    return Transaction.fromJson(decoded);
  }

  /// POST /api/v1/transaction/`<transaction_id>`/start/
  Future<TransactionActionResult> startTransaction(String transactionId) =>
      _postAction('transaction/$transactionId/start/');

  /// POST /api/v1/transaction/`<transaction_id>`/cancel/
  Future<TransactionActionResult> cancelReadyTransaction(
    String transactionId,
  ) => _postAction('transaction/$transactionId/cancel/');

  /// POST /api/v1/transaction/`<transaction_id>`/validate-resi/
  Future<TransactionActionResult> validateResi(String transactionId) =>
      _postAction('transaction/$transactionId/validate-resi/');

  /// POST /api/v1/transaction/`<transaction_id>`/unvalidate-resi/
  Future<TransactionActionResult> unvalidateResi(String transactionId) =>
      _postAction('transaction/$transactionId/unvalidate-resi/');

  /// POST /api/v1/transaction/`<transaction_id>`/confirm-received/
  Future<TransactionActionResult> confirmReceived(String transactionId) =>
      _postAction('transaction/$transactionId/confirm-received/');

  Future<TransactionActionResult> _postAction(String path) async {
    final decoded = await _api.request('POST', path);
    return (
      message: decoded['message'] as String? ?? 'Success',
      transaction: Transaction.fromJson(
        decoded['transaction'] as Map<String, dynamic>,
      ),
    );
  }
}
