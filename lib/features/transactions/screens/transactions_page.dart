import 'package:flutter/material.dart';

// Adjust these import paths to match where you placed your model and screen
import 'package:swapify_mobile/features/transactions/models/transaction.dart';
import 'package:swapify_mobile/features/transactions/screens/transaction_detail.dart';
import 'package:swapify_mobile/features/transactions/screens/transaction_update_sheet.dart';

class TransactionsPage extends StatelessWidget {
  const TransactionsPage({super.key});

  void _openDummyDetail(BuildContext context) {
    final now = DateTime.now();

    final dummyTransaction = Transaction(
      id: '8f14e45f-ea3c-4a1b-9c2d-7e8f9a0b1c2d',
      swapRequest: '3b241101-e2bb-4255-8caf-4136c566a962',
      method: TransactionMethod.meetup,
      status: TransactionStatus.waiting,
      meetupLocation: "Dummy Park",
      meetupDate: now.add(const Duration(days: 3)),
      requesterCourier: 'JNE Regular',
      requesterResi: 'JP1234567890',
      requesterDeliveryEstimate: now.add(const Duration(days: 2)),
      requesterResiValid: true,
      ownerCourier: 'J&T Express',
      ownerResi: 'JT9876543210',
      ownerDeliveryEstimate: now.add(const Duration(days: 3)),
      ownerResiValid: false,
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
          requesterName: 'Dummy Requester',
          ownerName: 'Dummy Owner',
          offeredClothing: const SwapPieceItem(
            id: 'piece-1',
            name: 'Dummy Piece 1',
          ),
          requestedClothing: const SwapPieceItem(
            id: 'piece-2',
            name: 'Dummy Piece 2',
          ),
          isRequester: true,
          onPieceTap: (piece) =>
              showMockAction(screenContext, 'Open ${piece.name}'),
          onUpdateInfo: () async {
            final updated = await showUpdateTransactionBottomSheet(
              screenContext,
              transaction: dummyTransaction,
              isRequester: true,
            );
            if (updated != null) {
              // Update local state (for dummy preview) or send updated.toJson() via PATCH
            }
          },
          onToggleReady: () => showMockAction(screenContext, 'Toggle Ready'),
          onToggleValidateResi: () =>
              showMockAction(screenContext, 'Validate Partner Resi'),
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