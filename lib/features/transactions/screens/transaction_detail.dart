import 'package:flutter/material.dart';
import 'package:swapify_mobile/features/transactions/models/transaction.dart';
import 'package:swapify_mobile/features/transactions/services/transaction_service.dart';
import 'package:swapify_mobile/features/transactions/screens/transaction_update_sheet.dart';

/// Lightweight summary of a clothing item in the swap request.
class SwapPieceItem {
  const SwapPieceItem({
    required this.id,
    required this.name,
    this.imageUrl,
  });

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
    required this.token,
    this.service,
    this.offeredClothing,
    this.requestedClothing,
    this.hasReviewed = false,
    this.isSubmitting = false,
    this.onPieceTap,
    this.onConfirmReceived,
    this.onWriteReview,
  });

  final Transaction transaction;
  final String swapRequestStatus;
  final String requesterName;
  final String ownerName;
  final bool isRequester;
  final String token;
  final TransactionService? service;
  final SwapPieceItem? offeredClothing;
  final SwapPieceItem? requestedClothing;
  final bool hasReviewed;
  final bool isSubmitting;

  final ValueChanged<SwapPieceItem>? onPieceTap;
  final VoidCallback? onConfirmReceived;
  final VoidCallback? onWriteReview;

  @override
  State<TransactionDetailScreen> createState() =>
      _TransactionDetailScreenState();
}

class _TransactionDetailScreenState extends State<TransactionDetailScreen> {
  // Design palette tokens
  static const _maroon = Color(0xFF6B141A);
  static const _blushSurface = Color(0xFFFCF6F6);
  static const _blushBorder = Color(0xFFF1E5E5);
  static const _avatarBg = Color(0xFFF6E7E7);
  static const _beigeSurface = Color(0xFFF6F4EF);
  static const _oliveInk = Color(0xFF5C5849);
  static const _emerald = Color(0xFF1E7E50);
  static const _emeraldBg = Color(0xFFE5F5EC);
  static const _amberDot = Color(0xFFE29D21);
  static const _amberText = Color(0xFF9C6914);
  static const _amberBg = Color(0xFFFDF6DF);
  static const _crimson = Color(0xFFB83B3B);
  static const _crimsonBg = Color(0xFFFCEAEA);
  static const _textPrimary = Color(0xFF1C1919);
  static const _textMuted = Color(0xFF8E8888);
  static const _borderSubtle = Color(0xFFECE8E8);

  late Transaction _transaction;
  late final TransactionService _service;

  @override
  void initState() {
    super.initState();
    _transaction = widget.transaction;
    _service = widget.service ?? TransactionService();
  }

  @override
  void didUpdateWidget(covariant TransactionDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.transaction != widget.transaction) {
      _transaction = widget.transaction;
    }
  }

  Future<void> _handleUpdateInfo() async {
    final saved = await showUpdateTransactionBottomSheet(
      context,
      transaction: _transaction,
      isRequester: widget.isRequester,
      service: _service,
      token: widget.token,
    );

    if (saved != null && mounted) {
      setState(() => _transaction = saved);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Swap information updated.')),
      );
    }
  }
  bool _isActionSubmitting = false;

  bool get _isBusy => widget.isSubmitting || _isActionSubmitting;

  Future<void> _handleToggleValidateResi() async {
    final txId = _transaction.id;
    if (txId == null || _isBusy) return;

    final partnerResiValid = widget.isRequester
        ? _transaction.ownerResiValid
        : _transaction.requesterResiValid;

    setState(() => _isActionSubmitting = true);

    try {
      final result = partnerResiValid
          ? await _service.unvalidateResi(txId, token: widget.token)
          : await _service.validateResi(txId, token: widget.token);

      if (!mounted) return;
      setState(() {
        _transaction = result.transaction;
        _isActionSubmitting = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.message)),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _isActionSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _isActionSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Network error. Could not update tracking validation.'),
        ),
      );
    }
  }

  Future<void> _handleToggleReady() async {
    final txId = _transaction.id;
    if (txId == null || _isBusy) return;

    final myStarted = widget.isRequester
        ? _transaction.requesterStarted
        : _transaction.ownerStarted;

    setState(() => _isActionSubmitting = true);

    try {
      final result = myStarted
          ? await _service.cancelReadyTransaction(txId, token: widget.token)
          : await _service.startTransaction(txId, token: widget.token);

      if (!mounted) return;
      setState(() {
        _transaction = result.transaction;
        _isActionSubmitting = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.message)),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _isActionSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _isActionSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Network error. Could not update ready status.'),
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
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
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
                  color: Color(0xFFF5F3F2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.chevron_left,
                  color: _textPrimary,
                  size: 22,
                ),
              ),
            ),
          ),
        ),
        title: const Text(
          'Swap Information',
          style: TextStyle(
            color: _textPrimary,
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
                          color: _textPrimary,
                        ),
                      ),
                      const SizedBox(height: 14),
                      _buildProgressStepper(),
                      const SizedBox(height: 24),
                      if (_transaction.method == TransactionMethod.meetup)
                        _buildMeetupSection()
                      else
                        _buildDeliverySection(),
                      const SizedBox(height: 24),
                      const Text(
                        'Receipt confirmations',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: _textPrimary,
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
    final statusBadge = switch (_transaction.status) {
      TransactionStatus.waiting => (
          label: 'Waiting',
          bg: _amberBg,
          dot: _amberDot,
          text: _amberText,
        ),
      TransactionStatus.inProgress => (
          label: 'In Progress',
          bg: const Color(0xFFEAF2FE),
          dot: const Color(0xFF2563EB),
          text: const Color(0xFF1D4ED8),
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
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _blushSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _blushBorder),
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
                    const Text(
                      'Swap ID',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: _textMuted,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _shortSwapId(_transaction.id),
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: _textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: statusBadge.bg,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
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
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Divider(height: 1, color: _blushBorder),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Accepted on',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: _textMuted,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _transaction.createdAt != null
                          ? _formatWibDateTime(
                              _transaction.createdAt,
                              includeZone: true,
                            )
                          : '-',
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: _textPrimary,
                        height: 1.3,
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
                    const Text(
                      'Method',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: _textMuted,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _methodLabel(_transaction.method),
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: _textPrimary,
                        height: 1.3,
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
        _transaction.requesterStarted && _transaction.ownerStarted;
    final isInProgress = _transaction.status == TransactionStatus.inProgress;
    final isCompleted = _transaction.status == TransactionStatus.completed;

    final String step2Subtitle;
    if (bothStarted || isInProgress || isCompleted) {
      step2Subtitle = 'Both participants confirmed';
    } else if (!_transaction.requesterStarted && !_transaction.ownerStarted) {
      step2Subtitle = 'Waiting for both participants';
    } else if (!_transaction.requesterStarted) {
      step2Subtitle = 'Waiting for ${widget.requesterName}';
    } else {
      step2Subtitle = 'Waiting for ${widget.ownerName}';
    }

    final step3Subtitle = _transaction.method == TransactionMethod.meetup
        ? 'Meet & check the items'
        : 'Ship & receive the items';

    final steps = [
      _StepData(
        number: 1,
        title: 'Swap accepted',
        subtitle: _transaction.createdAt != null
            ? _formatWibDateTime(_transaction.createdAt, includeYear: false)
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
        subtitle: widget.hasReviewed ? 'Review submitted' : 'Leave a review',
        state: isCompleted
            ? _StepVisualState.completed
            : _StepVisualState.upcoming,
      ),
    ];

    return Column(
      children: [
        for (int i = 0; i < steps.length; i++)
          _ProgressStepTile(
            data: steps[i],
            isLast: i == steps.length - 1,
          ),
      ],
    );
  }

  Widget _buildMeetupSection() {
    final hasDate = _transaction.meetupDate != null;
    final hasLocation = _transaction.meetupLocation?.isNotEmpty ?? false;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Meetup information',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: _textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _beigeSurface,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            children: [
              _InfoIconRow(
                icon: Icons.calendar_today_outlined,
                title: 'Meetup date & time',
                value: hasDate
                    ? _formatWibDateTime(
                        _transaction.meetupDate,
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
                    ? _transaction.meetupLocation!
                    : 'Not specified yet',
                isPlaceholder: !hasLocation,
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
            color: _textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        _DeliveryInfoCard(
          name: widget.isRequester
              ? '${widget.requesterName} (you)'
              : widget.requesterName,
          isVerified: _transaction.requesterResiValid,
          courier: _transaction.requesterCourier,
          resi: _transaction.requesterResi,
          eta: _transaction.requesterDeliveryEstimate != null
              ? _formatWibDateTime(
                  _transaction.requesterDeliveryEstimate,
                  includeZone: true,
                )
              : null,
        ),
        const SizedBox(height: 10),
        _DeliveryInfoCard(
          name: !widget.isRequester
              ? '${widget.ownerName} (you)'
              : widget.ownerName,
          isVerified: _transaction.ownerResiValid,
          courier: _transaction.ownerCourier,
          resi: _transaction.ownerResi,
          eta: _transaction.ownerDeliveryEstimate != null
              ? _formatWibDateTime(
                  _transaction.ownerDeliveryEstimate,
                  includeZone: true,
                )
              : null,
        ),
      ],
    );
  }

  Widget _buildConfirmationCards() {
    final bothStarted =
        _transaction.requesterStarted && _transaction.ownerStarted;

    final requesterPositive = bothStarted
        ? _transaction.requesterReceived
        : _transaction.requesterStarted;
    final requesterBadgeText = bothStarted
        ? (_transaction.requesterReceived ? 'Received' : 'Not confirmed')
        : (_transaction.requesterStarted ? 'Ready to start!' : 'Not confirmed');

    final ownerPositive =
        bothStarted ? _transaction.ownerReceived : _transaction.ownerStarted;
    final ownerBadgeText = bothStarted
        ? (_transaction.ownerReceived ? 'Received' : 'Not confirmed')
        : (_transaction.ownerStarted ? 'Ready to start!' : 'Not confirmed');

    return Column(
      children: [
        _ParticipantConfirmationRow(
          rawName: widget.requesterName,
          displayName: widget.isRequester
              ? '${widget.requesterName} (you)'
              : widget.requesterName,
          badgeText: requesterBadgeText,
          isPositive: requesterPositive,
        ),
        const SizedBox(height: 10),
        _ParticipantConfirmationRow(
          rawName: widget.ownerName,
          displayName: !widget.isRequester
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

    if (_transaction.status == TransactionStatus.waiting && isAccepted) {
      final isDelivery = _transaction.method == TransactionMethod.delivery;
      final bothResiValid =
          _transaction.requesterResiValid && _transaction.ownerResiValid;
      final myStarted = widget.isRequester
          ? _transaction.requesterStarted
          : _transaction.ownerStarted;
      final partnerResiValid = widget.isRequester
          ? _transaction.ownerResiValid
          : _transaction.requesterResiValid;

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
            child: OutlinedButton(
              onPressed: widget.isSubmitting ? null : _handleUpdateInfo,
              style: OutlinedButton.styleFrom(
                foregroundColor: _maroon,
                side: const BorderSide(color: _maroon, width: 1.3),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: const StadiumBorder(),
              ),
              child: const Text(
                'Update info',
                style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: FilledButton(
              onPressed: widget.isSubmitting ? null : primaryAction,
              style: FilledButton.styleFrom(
                backgroundColor: _maroon,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: const StadiumBorder(),
              ),
              child: Text(
                primaryLabel,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      );
    } else if (_transaction.status == TransactionStatus.inProgress &&
        isAccepted) {
      final myReceived = widget.isRequester
          ? _transaction.requesterReceived
          : _transaction.ownerReceived;

      if (myReceived) {
        content = const Text(
          'Your item has been confirmed. Waiting for your partner to confirm theirs.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13.5, color: _textMuted),
        );
      } else {
        content = SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: widget.isSubmitting ? null : widget.onConfirmReceived,
            style: FilledButton.styleFrom(
              backgroundColor: _maroon,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: const StadiumBorder(),
            ),
            child: const Text(
              'Confirm Clothes Received',
              style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
            ),
          ),
        );
      }
    } else if (_transaction.status == TransactionStatus.completed) {
      if (widget.hasReviewed) {
        content = const Text(
          'Review submitted. Thank you for sharing your experience.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13.5, color: _textMuted),
        );
      } else {
        content = SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: widget.isSubmitting ? null : widget.onWriteReview,
            style: FilledButton.styleFrom(
              backgroundColor: _maroon,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: const StadiumBorder(),
            ),
            child: const Text(
              'Write a Review',
              style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
            ),
          ),
        );
      }
    } else {
      content = const Text(
        'Actions are unavailable for this exchange.',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 13.5, color: _textMuted),
      );
    }

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: _borderSubtle)),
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
  const _ProgressStepTile({
    required this.data,
    required this.isLast,
  });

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
      circleChild = const Icon(Icons.check, size: 15, color: Colors.white);
    } else if (isActive) {
      circleBg = _TransactionDetailScreenState._maroon;
      circleBorder = null;
      circleChild = Text(
        '${data.number}',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
        ),
      );
    } else {
      circleBg = const Color(0xFFF3F0F0);
      circleBorder = const Color(0xFFE2DCDC);
      circleChild = Text(
        '${data.number}',
        style: const TextStyle(
          color: _TransactionDetailScreenState._textMuted,
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
        ),
      );
    }

    final titleColor = (isCompleted || isActive)
        ? _TransactionDetailScreenState._textPrimary
        : _TransactionDetailScreenState._textMuted;

    final lineColor = isCompleted
        ? _TransactionDetailScreenState._emerald
        : const Color(0xFFE5E0E0);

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
                    color: _TransactionDetailScreenState._textMuted,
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
            color: Colors.white,
            shape: BoxShape.circle,
          ),
          child: Icon(
            icon,
            size: 19,
            color: _TransactionDetailScreenState._oliveInk,
          ),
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
                  color: _TransactionDetailScreenState._oliveInk,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: TextStyle(
                  fontSize: 12.5,
                  color: isPlaceholder
                      ? _TransactionDetailScreenState._textMuted
                      : _TransactionDetailScreenState._textPrimary,
                  fontWeight:
                      isPlaceholder ? FontWeight.normal : FontWeight.w500,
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
  });

  final String name;
  final bool isVerified;
  final String? courier;
  final String? resi;
  final String? eta;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _TransactionDetailScreenState._beigeSurface,
        borderRadius: BorderRadius.circular(18),
      ),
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
                    color: _TransactionDetailScreenState._textPrimary,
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
          _InfoIconRow(
            icon: Icons.local_shipping_outlined,
            title: 'Courier & tracking',
            value: (courier?.isNotEmpty ?? false) || (resi?.isNotEmpty ?? false)
                ? '${courier ?? '-'} • ${resi ?? '-'}'
                : 'Not provided yet',
            isPlaceholder:
                !(courier?.isNotEmpty ?? false) && !(resi?.isNotEmpty ?? false),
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
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _TransactionDetailScreenState._borderSubtle),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: _TransactionDetailScreenState._avatarBg,
              shape: BoxShape.circle,
            ),
            child: Text(
              _initials(rawName),
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: _TransactionDetailScreenState._maroon,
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
                color: _TransactionDetailScreenState._textPrimary,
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