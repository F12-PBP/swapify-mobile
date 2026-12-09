import 'package:flutter/material.dart';

import 'package:swapify_mobile/features/transactions/models/transaction.dart';
import 'package:swapify_mobile/features/transactions/services/transaction_service.dart';

/// Opens the bottom sheet for updating swap method and meetup/delivery details.
/// Returns the updated [Transaction] when saved, or `null` if dismissed.
Future<Transaction?> showUpdateTransactionBottomSheet(
  BuildContext context, {
  required Transaction transaction,
  required bool isRequester,
  required TransactionService service,
}) {
  return showModalBottomSheet<Transaction>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => _UpdateTransactionBottomSheet(
      transaction: transaction,
      isRequester: isRequester,
      service: service,
    ),
  );
}

class _UpdateTransactionBottomSheet extends StatefulWidget {
  const _UpdateTransactionBottomSheet({
    required this.transaction,
    required this.isRequester,
    required this.service,
  });

  final Transaction transaction;
  final bool isRequester;
  final TransactionService service;

  @override
  State<_UpdateTransactionBottomSheet> createState() =>
      _UpdateTransactionBottomSheetState();
}

class _UpdateTransactionBottomSheetState
    extends State<_UpdateTransactionBottomSheet> {
  // Design tokens matching the Swapify sheet
  static const _maroon = Color(0xFF6B141A);
  static const _pillTrackBg = Color(0xFFF3F1F0);
  static const _inputFill = Color(0xFFF4F2F1);
  static const _textPrimary = Color(0xFF1C1919);
  static const _textMuted = Color(0xFF8A8383);
  static const _hintText = Color(0xFFA59E9E);
  static const _errorCrimson = Color(0xFFB83B3B);
  static const _errorBg = Color(0xFFFCEAEA);

  late TransactionMethod _selectedMethod;

  // Meetup controllers & state
  DateTime? _meetupDate;
  late final TextEditingController _meetupLocationController;

  // Delivery controllers & state (bound to the current user's role)
  late final TextEditingController _courierController;
  late final TextEditingController _resiController;
  DateTime? _deliveryEstimate;

  String? _bannerError;
  final Map<String, String> _fieldErrors = {};

  @override
  void initState() {
    super.initState();
    final tx = widget.transaction;
    _selectedMethod = tx.method;

    _meetupDate = tx.meetupDate;
    _meetupLocationController = TextEditingController(
      text: tx.meetupLocation ?? '',
    );

    if (widget.isRequester) {
      _courierController = TextEditingController(
        text: tx.requesterCourier ?? '',
      );
      _resiController = TextEditingController(text: tx.requesterResi ?? '');
      _deliveryEstimate = tx.requesterDeliveryEstimate;
    } else {
      _courierController = TextEditingController(text: tx.ownerCourier ?? '');
      _resiController = TextEditingController(text: tx.ownerResi ?? '');
      _deliveryEstimate = tx.ownerDeliveryEstimate;
    }
  }

  @override
  void dispose() {
    _meetupLocationController.dispose();
    _courierController.dispose();
    _resiController.dispose();
    super.dispose();
  }

  String _shortSwapId(String? id) {
    if (id == null || id.isEmpty) return '#-';
    final clean = id.startsWith('#') ? id.substring(1) : id;
    return '#${clean.length > 8 ? clean.substring(0, 8) : clean}';
  }

  String _formatShortWib(DateTime? dateTime) {
    if (dateTime == null) return '';
    final wib = dateTime.toUtc().add(const Duration(hours: 7));
    final dd = wib.day.toString().padLeft(2, '0');
    final mm = wib.month.toString().padLeft(2, '0');
    final yy = (wib.year % 100).toString().padLeft(2, '0');
    final hh = wib.hour.toString().padLeft(2, '0');
    final min = wib.minute.toString().padLeft(2, '0');
    return '$dd/$mm/$yy, $hh.$min';
  }

  Future<void> _pickDateTime({
    required DateTime? initialValue,
    required ValueChanged<DateTime> onSelected,
  }) async {
    final now = DateTime.now();
    final initialLocal = initialValue?.toLocal() ?? now;

    final pickedDate = await showDatePicker(
      context: context,
      initialDate: initialLocal,
      firstDate: now.subtract(const Duration(days: 30)),
      lastDate: now.add(const Duration(days: 365)),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: Theme.of(context).colorScheme
              .copyWith(primary: _maroon, onPrimary: Colors.white),
        ),
        child: child!,
      ),
    );

    if (pickedDate == null || !mounted) return;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initialLocal),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: Theme.of(context).colorScheme
              .copyWith(primary: _maroon, onPrimary: Colors.white),
        ),
        child: child!,
      ),
    );

    if (pickedTime == null || !mounted) return;

    final combined = DateTime(
      pickedDate.year,
      pickedDate.month,
      pickedDate.day,
      pickedTime.hour,
      pickedTime.minute,
    );
    onSelected(combined);
  }

  bool _isSaving = false;

  Future<void> _handleSave() async {
    if (_isSaving) return;

    setState(() {
      _bannerError = null;
      _fieldErrors.clear();
    });

    if (_selectedMethod == TransactionMethod.delivery) {
      if (_courierController.text.trim().isEmpty) {
        _fieldErrors['courier'] = 'Courier name is required for delivery.';
      }
      if (_resiController.text.trim().isEmpty) {
        _fieldErrors['resi'] = 'Tracking number is required for delivery.';
      }
      if (_deliveryEstimate == null) {
        _fieldErrors['eta'] = 'Delivery estimate is required.';
      }
      if (_fieldErrors.isNotEmpty) {
        setState(() {
          _bannerError = 'Tracking number, courier, and estimated arrival are required for delivery.';
        });
        return;
      }
    } else {
      if (_meetupDate == null) {
        _fieldErrors['meetupDate'] = 'Meetup date & time is required.';
      }
      if (_meetupLocationController.text.trim().isEmpty) {
        _fieldErrors['meetupLocation'] = 'Meetup location is required.';
      }
      if (_fieldErrors.isNotEmpty) {
        setState(() {});
        return;
      }
    }

    final tx = widget.transaction;
    final isMeetup = _selectedMethod == TransactionMethod.meetup;

    final draft = Transaction(
      id: tx.id,
      swapRequest: tx.swapRequest,
      method: _selectedMethod,
      status: tx.status,
      requesterCourier: isMeetup
          ? tx.requesterCourier
          : (widget.isRequester
                ? _courierController.text.trim()
                : tx.requesterCourier),
      requesterResi: isMeetup
          ? tx.requesterResi
          : (widget.isRequester
                ? _resiController.text.trim()
                : tx.requesterResi),
      requesterDeliveryEstimate: isMeetup
          ? tx.requesterDeliveryEstimate
          : (widget.isRequester
                ? _deliveryEstimate
                : tx.requesterDeliveryEstimate),
      requesterResiValid: isMeetup
          ? tx.requesterResiValid
          : (widget.isRequester ? false : tx.requesterResiValid),
      requesterReceived: tx.requesterReceived,
      requesterReceivedAt: tx.requesterReceivedAt,
      ownerCourier: isMeetup
          ? tx.ownerCourier
          : (!widget.isRequester
                ? _courierController.text.trim()
                : tx.ownerCourier),
      ownerResi: isMeetup
          ? tx.ownerResi
          : (!widget.isRequester ? _resiController.text.trim() : tx.ownerResi),
      ownerDeliveryEstimate: isMeetup
          ? tx.ownerDeliveryEstimate
          : (!widget.isRequester
                ? _deliveryEstimate
                : tx.ownerDeliveryEstimate),
      ownerResiValid: isMeetup
          ? tx.ownerResiValid
          : (!widget.isRequester ? false : tx.ownerResiValid),
      ownerReceived: tx.ownerReceived,
      ownerReceivedAt: tx.ownerReceivedAt,
      meetupDate: isMeetup ? _meetupDate : tx.meetupDate,
      meetupLocation: isMeetup
          ? _meetupLocationController.text.trim()
          : tx.meetupLocation,
      createdAt: tx.createdAt,
      completedAt: tx.completedAt,
      reportedAt: tx.reportedAt,
      requesterStarted: tx.requesterStarted,
      ownerStarted: tx.ownerStarted,
    );

    // 3. Send PATCH request to Django
    setState(() => _isSaving = true);

    try {
      final saved = await widget.service.updateTransaction(
        tx.id!,
        transaction: draft,
        isRequester: widget.isRequester,
      );

      if (!mounted) return;
      Navigator.of(context).pop(saved);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _bannerError = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _bannerError = 'Network error. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final safeBottom = MediaQuery.of(context).padding.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            24,
            12,
            24,
            safeBottom > 0 ? safeBottom + 12 : 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top drag handle
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFDCD6D4),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 18),

              // Title & Close Button
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Update swap info',
                          style: TextStyle(
                            fontFamily: 'serif',
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                            color: _maroon,
                            height: 1.15,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Update the details for swap ${_shortSwapId(widget.transaction.id)}.',
                          style: const TextStyle(
                            fontSize: 13.5,
                            color: _textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  InkWell(
                    onTap: () => Navigator.of(context).pop(),
                    borderRadius: BorderRadius.circular(999),
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: const BoxDecoration(
                        color: _pillTrackBg,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.close,
                        size: 20,
                        color: _textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Optional Validation Alert Banner
              if (_bannerError != null) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: _errorBg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: _errorCrimson.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.error_outline,
                        color: _errorCrimson,
                        size: 22,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _bannerError!,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: _errorCrimson,
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: () => setState(() => _bannerError = null),
                        child: const Icon(
                          Icons.close,
                          size: 18,
                          color: _errorCrimson,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Segmented Method Toggle
              _MethodSegmentedToggle(
                selected: _selectedMethod,
                onChanged: (method) {
                  setState(() {
                    _selectedMethod = method;
                    _bannerError = null;
                    _fieldErrors.clear();
                  });
                },
              ),
              const SizedBox(height: 22),

              // Conditional Form Fields
              if (_selectedMethod == TransactionMethod.meetup) ...[
                const _FieldLabel('Meetup date & time'),
                const SizedBox(height: 8),
                _PillPickerField(
                  valueText: _formatShortWib(_meetupDate),
                  placeholder: 'dd/mm/yy, --.--',
                  icon: Icons.calendar_today_outlined,
                  errorText: _fieldErrors['meetupDate'],
                  onTap: () => _pickDateTime(
                    initialValue: _meetupDate,
                    onSelected: (dt) => setState(() {
                      _meetupDate = dt;
                      _fieldErrors.remove('meetupDate');
                    }),
                  ),
                ),
                const SizedBox(height: 18),
                const _FieldLabel('Meetup location'),
                const SizedBox(height: 8),
                _PillTextField(
                  controller: _meetupLocationController,
                  placeholder: 'e.g. Central Park Mall Lobby',
                  icon: Icons.location_on_outlined,
                  errorText: _fieldErrors['meetupLocation'],
                  onChanged: (_) {
                    if (_fieldErrors.containsKey('meetupLocation')) {
                      setState(() => _fieldErrors.remove('meetupLocation'));
                    }
                  },
                ),
              ] else ...[
                _FieldLabel(
                  widget.isRequester
                      ? 'Your courier name'
                      : 'Owner courier name',
                ),
                const SizedBox(height: 8),
                _PillTextField(
                  controller: _courierController,
                  placeholder: 'e.g. JNE Regular',
                  icon: Icons.local_shipping_outlined,
                  errorText: _fieldErrors['courier'],
                  onChanged: (_) {
                    if (_fieldErrors.containsKey('courier')) {
                      setState(() => _fieldErrors.remove('courier'));
                    }
                  },
                ),
                const SizedBox(height: 16),
                _FieldLabel(
                  widget.isRequester
                      ? 'Your tracking number (Resi)'
                      : 'Owner tracking number (Resi)',
                ),
                const SizedBox(height: 8),
                _PillTextField(
                  controller: _resiController,
                  placeholder: 'e.g. JP1234567890',
                  icon: Icons.confirmation_number_outlined,
                  errorText: _fieldErrors['resi'],
                  onChanged: (_) {
                    if (_fieldErrors.containsKey('resi')) {
                      setState(() => _fieldErrors.remove('resi'));
                    }
                  },
                ),
                const SizedBox(height: 16),
                const _FieldLabel('Estimated arrival'),
                const SizedBox(height: 8),
                _PillPickerField(
                  valueText: _formatShortWib(_deliveryEstimate),
                  placeholder: 'dd/mm/yy, --.--',
                  icon: Icons.event_available_outlined,
                  errorText: _fieldErrors['eta'],
                  onTap: () => _pickDateTime(
                    initialValue: _deliveryEstimate,
                    onSelected: (dt) => setState(() {
                      _deliveryEstimate = dt;
                      _fieldErrors.remove('eta');
                    }),
                  ),
                ),
              ],

              const SizedBox(height: 26),

              // Cancel & Save Changes Pill Buttons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _isSaving
                          ? null
                          : () => Navigator.of(context).pop(),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _maroon,
                        side: const BorderSide(color: _maroon, width: 1.3),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: const StadiumBorder(),
                      ),
                      child: const Text(
                        'Cancel',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: _isSaving ? null : _handleSave,
                      style: FilledButton.styleFrom(
                        backgroundColor: _maroon,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: const StadiumBorder(),
                      ),
                      child: _isSaving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text(
                              'Save Changes',
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MethodSegmentedToggle extends StatelessWidget {
  const _MethodSegmentedToggle({
    required this.selected,
    required this.onChanged,
  });

  final TransactionMethod selected;
  final ValueChanged<TransactionMethod> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: _UpdateTransactionBottomSheetState._pillTrackBg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: LayoutBuilder(
              builder: (context, constraints) => AnimatedAlign(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                alignment: selected == TransactionMethod.meetup
                    ? Alignment.centerLeft
                    : Alignment.centerRight,
                child: Container(
                  width: constraints.maxWidth / 2,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(999),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.06),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: _SegmentOption(
                  label: 'Meet Up',
                  icon: Icons.location_on_outlined,
                  isSelected: selected == TransactionMethod.meetup,
                  onTap: () => onChanged(TransactionMethod.meetup),
                ),
              ),
              Expanded(
                child: _SegmentOption(
                  label: 'Delivery',
                  icon: Icons.local_shipping_outlined,
                  isSelected: selected == TransactionMethod.delivery,
                  onTap: () => onChanged(TransactionMethod.delivery),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SegmentOption extends StatelessWidget {
  const _SegmentOption({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final activeColor = isSelected
        ? _UpdateTransactionBottomSheetState._maroon
        : _UpdateTransactionBottomSheetState._textMuted;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 12),
        decoration: BoxDecoration(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18, color: activeColor),
            const SizedBox(width: 7),
            Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                color: activeColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 13.5,
        fontWeight: FontWeight.w600,
        color: _UpdateTransactionBottomSheetState._maroon,
      ),
    );
  }
}

class _PillTextField extends StatelessWidget {
  const _PillTextField({
    required this.controller,
    required this.placeholder,
    required this.icon,
    this.errorText,
    this.onChanged,
  });

  final TextEditingController controller;
  final String placeholder;
  final IconData icon;
  final String? errorText;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: controller,
          onChanged: onChanged,
          style: const TextStyle(
            fontSize: 14,
            color: _UpdateTransactionBottomSheetState._textPrimary,
          ),
          decoration: InputDecoration(
            hintText: placeholder,
            hintStyle: const TextStyle(
              fontSize: 14,
              color: _UpdateTransactionBottomSheetState._hintText,
            ),
            filled: true,
            fillColor: _UpdateTransactionBottomSheetState._inputFill,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 20,
              vertical: 15,
            ),
            suffixIcon: Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Icon(
                icon,
                size: 19,
                color: _UpdateTransactionBottomSheetState._textMuted,
              ),
            ),
            suffixIconConstraints: const BoxConstraints(
              minWidth: 40,
              minHeight: 40,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(999),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(999),
              borderSide: errorText != null
                  ? const BorderSide(
                      color: _UpdateTransactionBottomSheetState._errorCrimson,
                    )
                  : BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(999),
              borderSide: const BorderSide(
                color: _UpdateTransactionBottomSheetState._maroon,
                width: 1.2,
              ),
            ),
          ),
        ),
        if (errorText != null) ...[
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.only(left: 16),
            child: Text(
              errorText!,
              style: const TextStyle(
                fontSize: 12,
                color: _UpdateTransactionBottomSheetState._errorCrimson,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _PillPickerField extends StatelessWidget {
  const _PillPickerField({
    required this.valueText,
    required this.placeholder,
    required this.icon,
    required this.onTap,
    this.errorText,
  });

  final String valueText;
  final String placeholder;
  final IconData icon;
  final VoidCallback onTap;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final hasValue = valueText.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(999),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
            decoration: BoxDecoration(
              color: _UpdateTransactionBottomSheetState._inputFill,
              borderRadius: BorderRadius.circular(999),
              border: errorText != null
                  ? Border.all(
                      color: _UpdateTransactionBottomSheetState._errorCrimson,
                    )
                  : null,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    hasValue ? valueText : placeholder,
                    style: TextStyle(
                      fontSize: 14,
                      color: hasValue
                          ? _UpdateTransactionBottomSheetState._textPrimary
                          : _UpdateTransactionBottomSheetState._hintText,
                    ),
                  ),
                ),
                Icon(
                  icon,
                  size: 19,
                  color: _UpdateTransactionBottomSheetState._textMuted,
                ),
              ],
            ),
          ),
        ),
        if (errorText != null) ...[
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.only(left: 16),
            child: Text(
              errorText!,
              style: const TextStyle(
                fontSize: 12,
                color: _UpdateTransactionBottomSheetState._errorCrimson,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
