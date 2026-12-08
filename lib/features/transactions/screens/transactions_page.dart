import 'package:flutter/material.dart';

import 'package:swapify_mobile/features/transactions/models/transaction.dart';
import 'package:swapify_mobile/features/transactions/screens/transaction_detail.dart';
import 'package:swapify_mobile/features/transactions/services/transaction_service.dart';

class TransactionsPage extends StatelessWidget {
  const TransactionsPage({super.key});

  void _openDummyDetail(BuildContext context) {
    final now = DateTime.now();

    final dummyTransaction = Transaction(
      id: '4af8c760-fc64-4a1b-9c2d-7e8f9a0b1c2d',
      swapRequest: '3b241101-e2bb-4255-8caf-4136c566a962',
      method: TransactionMethod.meetup,
      status: TransactionStatus.waiting,
      createdAt: now.subtract(const Duration(hours: 5)),
    );

    void showMockAction(BuildContext screenContext, String action) {
      ScaffoldMessenger.of(screenContext).showSnackBar(
        SnackBar(content: Text('Triggered: $action')),
      );
    }

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (screenContext) => TransactionDetailScreen(
          transaction: dummyTransaction,
          swapRequestStatus: 'accepted',
          requesterName: 'dummyRequester',
          ownerName: 'dummyOwner',
          isRequester: false,
          token: 'dummy-token',
          // Remove `service` below to hit your real Django API
          service: _DummyTransactionService(),
          onConfirmReceived: () =>
              showMockAction(screenContext, 'Confirm Clothes Received'),
          onWriteReview: () => showMockAction(screenContext, 'Write a Review'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.local_shipping_outlined,
              size: 56,
              color: colorScheme.primary,
            ),
            const SizedBox(height: 16),
            Text(
              'Transactions',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Keep track of your exchanges here.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: () => _openDummyDetail(context),
              icon: const Icon(Icons.visibility_outlined),
              label: const Text('Preview Dummy Transaction'),
            ),
          ],
        ),
      ),
    );
  }
}

class _DummyTransactionService extends TransactionService {
  Transaction? _latest;

  @override
  Future<Transaction> updateTransaction(
    String transactionId, {
    required Transaction transaction,
    required bool isRequester,
    required String token,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    _latest = transaction;
    return transaction;
  }

  @override
  Future<TransactionActionResult> validateResi(
    String transactionId, {
    required String token,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    final current = _latest ?? _fallbackTx(transactionId);
    _latest = _copyWithResiValid(current, requesterValid: true);
    return (
      message: "You have validated the other's resi.",
      transaction: _latest!,
    );
  }

  @override
  Future<TransactionActionResult> unvalidateResi(
    String transactionId, {
    required String token,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    final current = _latest ?? _fallbackTx(transactionId);
    _latest = _copyWithResiValid(current, requesterValid: false);
    return (
      message: "You have unvalidated the other's resi.",
      transaction: _latest!,
    );
  }

  @override
  Future<TransactionActionResult> startTransaction(
    String transactionId, {
    required String token,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    final current = _latest ?? _fallbackTx(transactionId);
    _latest = _copyWithStarted(current, ownerStarted: true);
    return (
      message: 'You are ready. Waiting for the other party to be ready.',
      transaction: _latest!,
    );
  }

  @override
  Future<TransactionActionResult> cancelReadyTransaction(
    String transactionId, {
    required String token,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    final current = _latest ?? _fallbackTx(transactionId);
    _latest = _copyWithStarted(current, ownerStarted: false);
    return (
      message: 'You have unreadied yourself. You can now change the details.',
      transaction: _latest!,
    );
  }

  Transaction _fallbackTx(String id) => Transaction(
        id: id,
        swapRequest: '3b241101-e2bb-4255-8caf-4136c566a962',
        method: TransactionMethod.delivery,
        status: TransactionStatus.waiting,
      );

  Transaction _copyWithResiValid(
    Transaction tx, {
    required bool requesterValid,
  }) =>
    Transaction(
      id: tx.id,
      swapRequest: tx.swapRequest,
      method: tx.method,
      status: tx.status,
      requesterCourier: tx.requesterCourier,
      requesterResi: tx.requesterResi,
      requesterDeliveryEstimate: tx.requesterDeliveryEstimate,
      requesterResiValid: requesterValid,
      requesterReceived: tx.requesterReceived,
      requesterReceivedAt: tx.requesterReceivedAt,
      ownerCourier: tx.ownerCourier,
      ownerResi: tx.ownerResi,
      ownerDeliveryEstimate: tx.ownerDeliveryEstimate,
      ownerResiValid: tx.ownerResiValid,
      ownerReceived: tx.ownerReceived,
      ownerReceivedAt: tx.ownerReceivedAt,
      meetupDate: tx.meetupDate,
      meetupLocation: tx.meetupLocation,
      createdAt: tx.createdAt,
      completedAt: tx.completedAt,
      reportedAt: tx.reportedAt,
      requesterStarted: tx.requesterStarted,
      ownerStarted: tx.ownerStarted,
    );

  Transaction _copyWithStarted(
    Transaction tx, {
    required bool ownerStarted,
  }) {
    final bothReady = tx.requesterStarted && ownerStarted;
    return Transaction(
      id: tx.id,
      swapRequest: tx.swapRequest,
      method: tx.method,
      status: bothReady
          ? TransactionStatus.inProgress
          : TransactionStatus.waiting,
      requesterCourier: tx.requesterCourier,
      requesterResi: tx.requesterResi,
      requesterDeliveryEstimate: tx.requesterDeliveryEstimate,
      requesterResiValid: tx.requesterResiValid,
      requesterReceived: tx.requesterReceived,
      requesterReceivedAt: tx.requesterReceivedAt,
      ownerCourier: tx.ownerCourier,
      ownerResi: tx.ownerResi,
      ownerDeliveryEstimate: tx.ownerDeliveryEstimate,
      ownerResiValid: tx.ownerResiValid,
      ownerReceived: tx.ownerReceived,
      ownerReceivedAt: tx.ownerReceivedAt,
      meetupDate: tx.meetupDate,
      meetupLocation: tx.meetupLocation,
      createdAt: tx.createdAt,
      completedAt: tx.completedAt,
      reportedAt: tx.reportedAt,
      requesterStarted: tx.requesterStarted,
      ownerStarted: ownerStarted,
    );
  }
}