import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:swapify_mobile/core/theme/app_theme.dart'; // Adjust filename if needed
import 'package:swapify_mobile/core/widgets/swapy/mascot_motion.dart';
import 'package:swapify_mobile/features/transactions/models/transaction.dart';
import 'package:swapify_mobile/features/transactions/screens/transaction_update_sheet.dart';
import 'package:swapify_mobile/features/transactions/services/transaction_service.dart';
import 'package:swapify_mobile/core/api/api_client.dart';

/// Lightweight summary of a clothing item in the swap request.
class SwapPieceItem {
  const SwapPieceItem({required this.id, required this.name, this.imageUrl});

  final String id;
  final String name;
  final String? imageUrl;
}

class TransactionDetailScreen extends StatefulWidget {
  const TransactionDetailScreen({
    super.key,
    required this.transaction,
    required this.swapRequestStatus,
    required this.requesterName,
    required this.ownerName,
    required this.isRequester,
    required this.api,
    this.service,
    this.offeredClothing,
    this.requestedClothing,
    this.hasReviewed = false,
    this.isSubmitting = false,
    this.onWriteReview,
  });

  final Transaction transaction;
  final String swapRequestStatus;
  final String requesterName;
  final String ownerName;
  final bool isRequester;
  final ApiClient api;
  final TransactionService? service;
  final SwapPieceItem? offeredClothing;
  final SwapPieceItem? requestedClothing;
  final bool hasReviewed;
  final bool isSubmitting;

  final Future<bool> Function(BuildContext)? onWriteReview;

  @override
  State<TransactionDetailScreen> createState() =>
      _TransactionDetailScreenState();
}

class _TransactionDetailScreenState extends State<TransactionDetailScreen> {
  // Semantic status badge colors (not covered by SwapifyColors)
  static const _emerald = Color(0xFF1E7E50);
  static const _emeraldBg = Color(0xFFE5F5EC);
  static const _amberDot = Color(0xFFE29D21);
  static const _amberText = Color(0xFF9C6914);
  static const _amberBg = Color(0xFFFDF6DF);
  static const _crimson = Color(0xFFB83B3B);
  static const _crimsonBg = Color(0xFFFCEAEA);
  static const _infoBlue = Color(0xFF1D4ED8);
  static const _infoDot = Color(0xFF2563EB);
  static const _infoBg = Color(0xFFEAF2FE);

  late Transaction transaction;
  late final TransactionService service;
  late final bool isRequester;
  bool _isActionSubmitting = false;
  late bool _hasReviewed;

  bool get _isBusy => widget.isSubmitting || _isActionSubmitting;

  @override
  void initState() {
    super.initState();
    transaction = widget.transaction;
    service = widget.service ?? TransactionService(widget.api);
    isRequester = widget.isRequester;
    _hasReviewed = widget.hasReviewed;
  }

  Future<void> _writeReview() async {
    final submitted = await widget.onWriteReview?.call(context) ?? false;
    if (submitted && mounted) setState(() => _hasReviewed = true);
  }

  @override
  void didUpdateWidget(covariant TransactionDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.transaction != widget.transaction) {
      transaction = widget.transaction;
    }
  }

  Future<void> _handleUpdateInfo() async {
    final saved = await showUpdateTransactionBottomSheet(
      context,
      transaction: transaction,
      isRequester: isRequester,
      service: service,
    );

    if (saved != null && mounted) {
      setState(() => transaction = saved);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          showCloseIcon: true,
          content: Text('Swap information updated.'),
        ),
      );
    }
  }

  Future<void> _handleToggleValidateResi() async {
    final txId = transaction.id;
    if (txId == null || _isBusy) return;

    final partnerResiValid = isRequester
        ? transaction.ownerResiValid
        : transaction.requesterResiValid;

    setState(() => _isActionSubmitting = true);

    try {
      final result = partnerResiValid
          ? await service.unvalidateResi(txId)
          : await service.validateResi(txId);

      if (!mounted) return;
      setState(() {
        transaction = result.transaction;
        _isActionSubmitting = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(showCloseIcon: true, content: Text(result.message)),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _isActionSubmitting = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(showCloseIcon: true, content: Text(e.message)));
    } catch (_) {
      if (!mounted) return;
      setState(() => _isActionSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          showCloseIcon: true,
          content: Text('Network error. Could not update tracking validation.'),
        ),
      );
    }
  }

  Future<void> _handleToggleReady() async {
    final txId = transaction.id;
    if (txId == null || _isBusy) return;

    final myStarted = isRequester
        ? transaction.requesterStarted
        : transaction.ownerStarted;

    setState(() => _isActionSubmitting = true);

    try {
      final result = myStarted
          ? await service.cancelReadyTransaction(txId)
          : await service.startTransaction(txId);

      if (!mounted) return;
      setState(() {
        transaction = result.transaction;
        _isActionSubmitting = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(showCloseIcon: true, content: Text(result.message)),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _isActionSubmitting = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(showCloseIcon: true, content: Text(e.message)));
    } catch (_) {
      if (!mounted) return;
      setState(() => _isActionSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          showCloseIcon: true,
          content: Text('Network error. Could not update ready status.'),
        ),
      );
    }
  }

  Future<void> _handleConfirmReceived() async {
    final txId = transaction.id;
    if (txId == null || _isBusy) return;

    setState(() => _isActionSubmitting = true);

    try {
      final result = await service.confirmReceived(txId);

      if (!mounted) return;
      setState(() {
        transaction = result.transaction;
        _isActionSubmitting = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(showCloseIcon: true, content: Text(result.message)),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _isActionSubmitting = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(showCloseIcon: true, content: Text(e.message)));
    } catch (_) {
      if (!mounted) return;
      setState(() => _isActionSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          showCloseIcon: true,
          content: Text('Network error. Could not confirm item receipt.'),
        ),
      );
    }
  }

  String _formatWibDateTime(
    DateTime? dateTime, {
    bool includeYear = true,
    bool includeZone = false,
  }) {
    if (dateTime == null) return '';
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final wib = dateTime.toUtc().add(const Duration(hours: 7));
    final day = wib.day.toString().padLeft(2, '0');
    final month = months[wib.month - 1];
    final yearPart = includeYear ? ' ${wib.year}' : '';
    final hour = wib.hour.toString().padLeft(2, '0');
    final minute = wib.minute.toString().padLeft(2, '0');
    final zonePart = includeZone ? ' WIB' : '';
    return '$day $month$yearPart, $hour.$minute$zonePart';
  }

  String _shortSwapId(String? id) {
    if (id == null || id.isEmpty) return '#-';
    final clean = id.startsWith('#') ? id.substring(1) : id;
    return '#${clean.length > 13 ? clean.substring(0, 13) : clean}';
  }

  String _methodLabel(TransactionMethod method) {
    return switch (method) {
      TransactionMethod.meetup => 'Meetup',
      TransactionMethod.delivery => 'Delivery',
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SwapifyColors.surface,
      appBar: AppBar(
        backgroundColor: SwapifyColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        leadingWidth: 68,
        leading: Padding(
          padding: const EdgeInsets.only(left: 16),
          child: Center(
            child: InkWell(
              onTap: () => Navigator.of(context).maybePop(),
              borderRadius: BorderRadius.circular(999),
              child: Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(
                  color: SwapifyColors.background,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.chevron_left,
                  color: SwapifyColors.text,
                  size: 22,
                ),
              ),
            ),
          ),
        ),
        title: const Text(
          'Swap Information',
          style: TextStyle(
            color: SwapifyColors.text,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 600),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildSummaryCard(),
                      const SizedBox(height: 24),
                      const Text(
                        'Swap progress',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: SwapifyColors.text,
                        ),
                      ),
                      const SizedBox(height: 14),
                      _buildProgressStepper(),
                      const SizedBox(height: 24),
                      if (transaction.method == TransactionMethod.meetup)
                        _buildMeetupSection()
                      else
                        _buildDeliverySection(),
                      const SizedBox(height: 24),
                      if (transaction.status == TransactionStatus.waiting)
                        const Text(
                          'The exchange will start once both parties have readied.',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: SwapifyColors.text,
                          ),
                        )
                      else
                        const Text(
                          'Receipt confirmations',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: SwapifyColors.text,
                          ),
                        ),
                      const SizedBox(height: 12),
                      _buildConfirmationCards(),
                    ],
                  ),
                ),
              ),
            ),
          ),
          _buildBottomBar(context),
        ],
      ),
    );
  }

  Widget _buildSummaryCard() {
    final labelColor = SwapifyColors.surface.withValues(alpha: 0.72);
    const valueColor = SwapifyColors.surface;
    final dividerColor = SwapifyColors.surface.withValues(alpha: 0.16);

    final statusBadge = switch (transaction.status) {
      TransactionStatus.waiting => (
        label: 'Waiting',
        bg: _amberBg,
        dot: _amberDot,
        text: _amberText,
      ),
      TransactionStatus.inProgress => (
        label: 'In Progress',
        bg: _infoBg,
        dot: _infoDot,
        text: _infoBlue,
      ),
      TransactionStatus.completed => (
        label: 'Completed',
        bg: _emeraldBg,
        dot: _emerald,
        text: _emerald,
      ),
      TransactionStatus.cancelled => (
        label: 'Cancelled',
        bg: _crimsonBg,
        dot: _crimson,
        text: _crimson,
      ),
      TransactionStatus.disputed => (
        label: 'Disputed',
        bg: _crimsonBg,
        dot: _crimson,
        text: _crimson,
      ),
    };

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: SwapifyColors.primary,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Swap ID',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: labelColor,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _shortSwapId(transaction.id),
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: valueColor,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: statusBadge.bg,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: statusBadge.dot,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      statusBadge.label,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: statusBadge.text,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Divider(height: 1, color: dividerColor),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Accepted on',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: labelColor,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      transaction.createdAt != null
                          ? _formatWibDateTime(
                              transaction.createdAt,
                              includeZone: true,
                            )
                          : '-',
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: valueColor,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Method',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: labelColor,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _methodLabel(transaction.method),
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: valueColor,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildProgressStepper() {
    final bothStarted =
        transaction.requesterStarted && transaction.ownerStarted;
    final isInProgress = transaction.status == TransactionStatus.inProgress;
    final isCompleted = transaction.status == TransactionStatus.completed;

    final String step2Subtitle;
    if (bothStarted || isInProgress || isCompleted) {
      step2Subtitle = 'Both participants confirmed';
    } else if (!transaction.requesterStarted && !transaction.ownerStarted) {
      step2Subtitle = 'Waiting for both participants';
    } else if (!transaction.requesterStarted) {
      step2Subtitle = 'Waiting for ${widget.requesterName}';
    } else {
      step2Subtitle = 'Waiting for ${widget.ownerName}';
    }

    final step3Subtitle = transaction.method == TransactionMethod.meetup
        ? 'Meet & check the items'
        : 'Ship & receive the items';

    final steps = [
      _StepData(
        number: 1,
        title: 'Swap accepted',
        subtitle: transaction.createdAt != null
            ? _formatWibDateTime(transaction.createdAt, includeYear: false)
            : 'Accepted',
        state: _StepVisualState.completed,
      ),
      _StepData(
        number: 2,
        title: 'Both confirm details',
        subtitle: step2Subtitle,
        state: (bothStarted || isInProgress || isCompleted)
            ? _StepVisualState.completed
            : _StepVisualState.active,
      ),
      _StepData(
        number: 3,
        title: 'Exchange pieces',
        subtitle: step3Subtitle,
        state: isCompleted
            ? _StepVisualState.completed
            : (isInProgress
                  ? _StepVisualState.active
                  : _StepVisualState.upcoming),
      ),
      _StepData(
        number: 4,
        title: 'Completed',
        subtitle: _hasReviewed ? 'Review submitted' : 'Leave a review',
        state: isCompleted
            ? _StepVisualState.completed
            : _StepVisualState.upcoming,
      ),
    ];

    return Column(
      children: [
        for (int i = 0; i < steps.length; i++)
          _ProgressStepTile(data: steps[i], isLast: i == steps.length - 1),
      ],
    );
  }

  Widget _buildMeetupSection() {
    final hasDate = transaction.meetupDate != null;
    final hasLocation = transaction.meetupLocation?.isNotEmpty ?? false;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Meetup information',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: SwapifyColors.text,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: SwapifyColors.background,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 112, 16),
                child: Column(
                  children: [
                    _InfoIconRow(
                      icon: Icons.calendar_today_outlined,
                      title: 'Meetup date & time',
                      value: hasDate
                          ? _formatWibDateTime(
                              transaction.meetupDate,
                              includeZone: true,
                            )
                          : 'Not specified yet',
                      isPlaceholder: !hasDate,
                    ),
                    const SizedBox(height: 16),
                    _InfoIconRow(
                      icon: Icons.location_on_outlined,
                      title: 'Meetup location',
                      value: hasLocation
                          ? transaction.meetupLocation!
                          : 'Not specified yet',
                      isPlaceholder: !hasLocation,
                    ),
                  ],
                ),
              ),
              Positioned(
                right: 0,
                bottom: 0,
                child: IgnorePointer(
                  child: MascotMotion(
                    style: MascotMotionStyle.bumps,
                    child: SvgPicture.asset(
                      'assets/images/transaction/mascot_riding.svg',
                      width: 104,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDeliverySection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Delivery information',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: SwapifyColors.text,
          ),
        ),
        const SizedBox(height: 12),
        _DeliveryInfoCard(
          name: isRequester
              ? '${widget.requesterName} (you)'
              : widget.requesterName,
          isVerified: transaction.requesterResiValid,
          courier: transaction.requesterCourier,
          resi: transaction.requesterResi,
          eta: transaction.requesterDeliveryEstimate != null
              ? _formatWibDateTime(
                  transaction.requesterDeliveryEstimate,
                  includeZone: true,
                )
              : null,
          showMascot: false,
        ),
        const SizedBox(height: 10),
        _DeliveryInfoCard(
          name: !isRequester ? '${widget.ownerName} (you)' : widget.ownerName,
          isVerified: transaction.ownerResiValid,
          courier: transaction.ownerCourier,
          resi: transaction.ownerResi,
          eta: transaction.ownerDeliveryEstimate != null
              ? _formatWibDateTime(
                  transaction.ownerDeliveryEstimate,
                  includeZone: true,
                )
              : null,
          showMascot: true,
        ),
      ],
    );
  }

  Widget _buildConfirmationCards() {
    final bothStarted =
        transaction.requesterStarted && transaction.ownerStarted;

    final requesterPositive = bothStarted
        ? transaction.requesterReceived
        : transaction.requesterStarted;
    final requesterBadgeText = bothStarted
        ? (transaction.requesterReceived ? 'Received' : 'Not confirmed')
        : (transaction.requesterStarted ? 'Ready to start!' : 'Not confirmed');

    final ownerPositive = bothStarted
        ? transaction.ownerReceived
        : transaction.ownerStarted;
    final ownerBadgeText = bothStarted
        ? (transaction.ownerReceived ? 'Received' : 'Not confirmed')
        : (transaction.ownerStarted ? 'Ready to start!' : 'Not confirmed');

    return Column(
      children: [
        _ParticipantConfirmationRow(
          rawName: widget.requesterName,
          displayName: isRequester
              ? '${widget.requesterName} (you)'
              : widget.requesterName,
          badgeText: requesterBadgeText,
          isPositive: requesterPositive,
        ),
        const SizedBox(height: 10),
        _ParticipantConfirmationRow(
          rawName: widget.ownerName,
          displayName: !isRequester
              ? '${widget.ownerName} (you)'
              : widget.ownerName,
          badgeText: ownerBadgeText,
          isPositive: ownerPositive,
        ),
      ],
    );
  }

  Widget _buildBottomBar(BuildContext context) {
    final isAccepted = widget.swapRequestStatus.toLowerCase() == 'accepted';
    final bottomInset = MediaQuery.of(context).padding.bottom;

    Widget content;

    if (transaction.status == TransactionStatus.waiting && isAccepted) {
      final isDelivery = transaction.method == TransactionMethod.delivery;
      final bothResiValid =
          transaction.requesterResiValid && transaction.ownerResiValid;
      final myStarted = isRequester
          ? transaction.requesterStarted
          : transaction.ownerStarted;
      final partnerResiValid = isRequester
          ? transaction.ownerResiValid
          : transaction.requesterResiValid;

      late final String primaryLabel;
      late final VoidCallback? primaryAction;

      if (!isDelivery || bothResiValid) {
        primaryLabel = myStarted ? 'Unready' : 'Ready to Exchange';
        primaryAction = _handleToggleReady;
      } else {
        primaryLabel = partnerResiValid ? 'Unvalidate Resi' : 'Validate Resi';
        primaryAction = _handleToggleValidateResi;
      }

      content = Row(
        children: [
          Expanded(
            // Inherits StadiumBorder, primary border, and text style from AppTheme.outlinedButtonTheme
            child: OutlinedButton(
              onPressed: _isBusy ? null : _handleUpdateInfo,
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: const Text('Update info'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            // Inherits primary/onPrimary from AppTheme.colorScheme
            child: FilledButton(
              onPressed: _isBusy ? null : primaryAction,
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: const StadiumBorder(),
              ),
              child: _isActionSubmitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: SwapifyColors.surface,
                      ),
                    )
                  : Text(
                      primaryLabel,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
            ),
          ),
        ],
      );
    } else if (transaction.status == TransactionStatus.inProgress &&
        isAccepted) {
      final myReceived = isRequester
          ? transaction.requesterReceived
          : transaction.ownerReceived;

      if (myReceived) {
        content = const Text(
          'Your item has been confirmed. Waiting for your partner to confirm theirs.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13.5, color: SwapifyColors.muted),
        );
      } else {
        content = SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: _isBusy ? null : _handleConfirmReceived,
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: const StadiumBorder(),
            ),
            child: const Text(
              'Confirm Clothes Received',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
          ),
        );
      }
    } else if (transaction.status == TransactionStatus.completed) {
      if (_hasReviewed) {
        content = const Text(
          'Review submitted. Thank you for sharing your experience.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13.5, color: SwapifyColors.muted),
        );
      } else {
        content = SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: _isBusy || widget.onWriteReview == null
                ? null
                : _writeReview,
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: const StadiumBorder(),
            ),
            child: const Text(
              'Write a Review',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
          ),
        );
      }
    } else {
      content = const Text(
        'Actions are unavailable for this exchange.',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 13.5, color: SwapifyColors.muted),
      );
    }

    return Container(
      decoration: const BoxDecoration(
        color: SwapifyColors.surface,
        border: Border(top: BorderSide(color: SwapifyColors.border)),
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        14,
        20,
        bottomInset > 0 ? bottomInset : 16,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: content,
        ),
      ),
    );
  }
}

enum _StepVisualState { completed, active, upcoming }

class _StepData {
  const _StepData({
    required this.number,
    required this.title,
    required this.subtitle,
    required this.state,
  });

  final int number;
  final String title;
  final String subtitle;
  final _StepVisualState state;
}

class _ProgressStepTile extends StatelessWidget {
  const _ProgressStepTile({required this.data, required this.isLast});

  final _StepData data;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final isCompleted = data.state == _StepVisualState.completed;
    final isActive = data.state == _StepVisualState.active;

    final Color circleBg;
    final Color? circleBorder;
    final Widget circleChild;

    if (isCompleted) {
      circleBg = _TransactionDetailScreenState._emerald;
      circleBorder = null;
      circleChild = const Icon(
        Icons.check,
        size: 15,
        color: SwapifyColors.surface,
      );
    } else if (isActive) {
      circleBg = SwapifyColors.primary;
      circleBorder = null;
      circleChild = Text(
        '${data.number}',
        style: const TextStyle(
          color: SwapifyColors.surface,
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
        ),
      );
    } else {
      circleBg = SwapifyColors.background;
      circleBorder = SwapifyColors.border;
      circleChild = Text(
        '${data.number}',
        style: const TextStyle(
          color: SwapifyColors.muted,
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
        ),
      );
    }

    final titleColor = (isCompleted || isActive)
        ? SwapifyColors.text
        : SwapifyColors.muted;

    final lineColor = isCompleted
        ? _TransactionDetailScreenState._emerald
        : SwapifyColors.border;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Container(
              width: 28,
              height: 28,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: circleBg,
                shape: BoxShape.circle,
                border: circleBorder != null
                    ? Border.all(color: circleBorder)
                    : null,
              ),
              child: circleChild,
            ),
            if (!isLast)
              Container(
                width: 2,
                height: 22,
                margin: const EdgeInsets.symmetric(vertical: 3),
                color: lineColor,
              ),
          ],
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  data.title,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: titleColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  data.subtitle,
                  style: const TextStyle(
                    fontSize: 12,
                    color: SwapifyColors.muted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _InfoIconRow extends StatelessWidget {
  const _InfoIconRow({
    required this.icon,
    required this.title,
    required this.value,
    this.isPlaceholder = false,
  });

  final IconData icon;
  final String title;
  final String value;
  final bool isPlaceholder;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: const BoxDecoration(
            color: SwapifyColors.surface,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 19, color: SwapifyColors.secondary),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: SwapifyColors.secondary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: TextStyle(
                  fontSize: 12.5,
                  color: isPlaceholder
                      ? SwapifyColors.muted
                      : SwapifyColors.text,
                  fontWeight: isPlaceholder
                      ? FontWeight.normal
                      : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DeliveryInfoCard extends StatelessWidget {
  const _DeliveryInfoCard({
    required this.name,
    required this.isVerified,
    this.courier,
    this.resi,
    this.eta,
    this.showMascot = false,
  });

  final String name;
  final bool isVerified;
  final String? courier;
  final String? resi;
  final String? eta;
  final bool showMascot;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: SwapifyColors.background,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        name,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: SwapifyColors.text,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: isVerified
                            ? _TransactionDetailScreenState._emeraldBg
                            : _TransactionDetailScreenState._amberBg,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        isVerified ? 'Verified' : 'Pending',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: isVerified
                              ? _TransactionDetailScreenState._emerald
                              : _TransactionDetailScreenState._amberText,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Padding(
                  padding: EdgeInsets.only(right: showMascot ? 96 : 0),
                  child: Column(
                    children: [
                      _InfoIconRow(
                        icon: Icons.local_shipping_outlined,
                        title: 'Courier & tracking',
                        value:
                            (courier?.isNotEmpty ?? false) ||
                                (resi?.isNotEmpty ?? false)
                            ? '${courier ?? '-'} • ${resi ?? '-'}'
                            : 'Not provided yet',
                        isPlaceholder:
                            !(courier?.isNotEmpty ?? false) &&
                            !(resi?.isNotEmpty ?? false),
                      ),
                      const SizedBox(height: 12),
                      _InfoIconRow(
                        icon: Icons.schedule_outlined,
                        title: 'Estimated arrival',
                        value: eta ?? 'Not provided yet',
                        isPlaceholder: eta == null,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (showMascot)
            Positioned(
              right: 0,
              bottom: 0,
              child: IgnorePointer(
                child: MascotMotion(
                  style: MascotMotionStyle.bumps,
                  child: SvgPicture.asset(
                    'assets/images/transaction/mascot_riding.svg',
                    width: 104,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ParticipantConfirmationRow extends StatelessWidget {
  const _ParticipantConfirmationRow({
    required this.rawName,
    required this.displayName,
    required this.badgeText,
    required this.isPositive,
  });

  final String rawName;
  final String displayName;
  final String badgeText;
  final bool isPositive;

  String _initials(String name) {
    final cleaned = name.trim();
    if (cleaned.isEmpty) return '?';
    final parts = cleaned.split(RegExp(r'\s+'));
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return cleaned.substring(0, cleaned.length >= 2 ? 2 : 1).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: SwapifyColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: SwapifyColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: SwapifyColors.primaryLight,
              shape: BoxShape.circle,
            ),
            child: Text(
              _initials(rawName),
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: SwapifyColors.primary,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              displayName,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: SwapifyColors.text,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: isPositive
                  ? _TransactionDetailScreenState._emeraldBg
                  : _TransactionDetailScreenState._crimsonBg,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              badgeText,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: isPositive
                    ? _TransactionDetailScreenState._emerald
                    : _TransactionDetailScreenState._crimson,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
