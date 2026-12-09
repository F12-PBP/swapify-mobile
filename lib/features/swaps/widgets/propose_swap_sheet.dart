import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:swapify_mobile/core/api/api_client.dart';
import 'package:swapify_mobile/core/theme/app_theme.dart';
import 'package:swapify_mobile/core/widgets/app_snackbar.dart';
import 'package:swapify_mobile/features/catalog/screens/clothing_form_page.dart';
import 'package:swapify_mobile/features/swaps/data/swap_repository.dart';
import 'package:swapify_mobile/features/swaps/models/swap_request.dart';
import 'package:swapify_mobile/features/swaps/state/swaps_controller.dart';
import 'package:swapify_mobile/features/swaps/widgets/swap_bits.dart';

/// Lets the person offer one of their pieces for [item], a piece as the
/// catalog endpoints return it.
Future<bool> proposeSwap(
  BuildContext context, {
  required ApiClient api,
  required Map<String, dynamic> item,
}) async {
  final sent = await showSwapSheet<bool>(
    context,
    (_) => ProposeSwapSheet(api: api, requested: SwapPiece.fromJson(item)),
  );
  if (sent != true || !context.mounted) return false;
  showAppMessage(
    context,
    'Swap request sent. Follow it under Swaps, in Sent.',
    kind: AppMessageKind.success,
  );
  return true;
}

class ProposeSwapButton extends StatelessWidget {
  const ProposeSwapButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: FilledButton.icon(
      style: swapFilledButton,
      onPressed: onPressed,
      icon: SvgPicture.asset('assets/images/swaps/swap.svg', width: 17),
      label: const Text('Propose a swap'),
    ),
  );
}

class ProposeSwapSheet extends StatefulWidget {
  const ProposeSwapSheet({
    super.key,
    required this.api,
    required this.requested,
  });

  final ApiClient api;
  final SwapPiece requested;

  @override
  State<ProposeSwapSheet> createState() => _ProposeSwapSheetState();
}

class _ProposeSwapSheetState extends State<ProposeSwapSheet> {
  late final _repository = SwapRepository(widget.api);
  final _message = TextEditingController();

  /// Pieces that can be offered, or `null` while they load.
  List<SwapPiece>? _pieces;

  /// How many available pieces can't be swapped the same way.
  int _mismatched = 0;
  SwapPiece? _offered;
  String? _loadError;
  String? _error;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _pieces = null;
      _loadError = null;
    });
    try {
      final mine = await _repository.myAvailablePieces();
      if (!mounted) return;
      final pieces = mine.where(widget.requested.sharesMethodWith).toList();
      setState(() {
        _pieces = pieces;
        _mismatched = mine.length - pieces.length;
        _offered = pieces
            .where((piece) => piece.uuid == _offered?.uuid)
            .firstOrNull;
      });
    } catch (error) {
      if (mounted) setState(() => _loadError = swapErrorMessage(error));
    }
  }

  Future<void> _listNew() async {
    final created = await Navigator.of(context).push<bool>(
      clothingFormRoute<bool>(
        context,
        (_) => ClothingFormPage(api: widget.api),
      ),
    );
    if (created == true && mounted) await _load();
  }

  Future<void> _send() async {
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await _repository.create(
        requested: widget.requested,
        offered: _offered!,
        message: _message.text.trim(),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _sending = false;
        _error = swapErrorMessage(error);
      });
    }
  }

  @override
  Widget build(BuildContext context) => SwapSheetBody(
    children: [
      SwapSheetHeader(
        title: 'Propose a swap',
        subtitle: Text.rich(
          TextSpan(
            text:
                'Offer one of your available pieces for '
                '${widget.requested.owner}’s ',
            children: [
              TextSpan(
                text: widget.requested.name,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  color: SwapifyColors.neutral120,
                ),
              ),
              const TextSpan(text: '.'),
            ],
          ),
          style: const TextStyle(
            fontSize: 14,
            height: 20 / 14,
            color: SwapifyColors.neutral90,
          ),
        ),
      ),
      _picker(),
      SwapTextBox(
        label: 'Your message for ${widget.requested.owner}',
        hint:
            'Hi ${widget.requested.owner}! I’d love to swap this with my '
            '${_offered?.name ?? 'piece'}...',
        controller: _message,
        enabled: !_sending,
        maxLength: 1000,
      ),
      _note(),
      if (_error != null) SwapErrorText(_error!),
      FilledButton(
        style: swapFilledButton,
        onPressed: _offered == null || _sending ? null : _send,
        child: Text(_sending ? 'Sending…' : 'Send Swap Request'),
      ),
    ],
  );

  Widget _picker() {
    final pieces = _pieces;
    final hint = _pickerHint;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Your piece to swap', style: swapSectionLabel),
            if (pieces != null)
              Text(
                pieces.length == 1 ? '1 piece' : '${pieces.length} pieces',
                style: const TextStyle(
                  fontSize: 12,
                  height: 16 / 12,
                  color: SwapifyColors.neutral70,
                ),
              ),
          ],
        ),
        if (_loadError != null) ...[
          SwapErrorText(_loadError!),
          OutlinedButton(
            style: swapOutlinedButton,
            onPressed: _load,
            child: const Text('Try again'),
          ),
        ] else if (pieces == null)
          const SizedBox(
            height: 140,
            child: Center(child: CircularProgressIndicator()),
          )
        else
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 10,
              children: [
                for (final piece in pieces)
                  _PieceOption(
                    piece: piece,
                    selected: piece == _offered,
                    onTap: _sending
                        ? null
                        : () => setState(() => _offered = piece),
                  ),
                _ListNewTile(onTap: _sending ? null : _listNew),
              ],
            ),
          ),
        if (hint != null)
          Text(
            hint,
            style: const TextStyle(
              fontSize: 12,
              height: 16 / 12,
              color: SwapifyColors.muted,
            ),
          ),
      ],
    );
  }

  String? get _pickerHint {
    if (_pieces == null) return null;
    if (_mismatched > 0) {
      return 'Not shown: $_mismatched of your pieces, because '
          '${widget.requested.owner}’s piece is swapped another way '
          '(meetup or delivery).';
    }
    if (_pieces!.isEmpty) {
      return 'You don’t have an available piece yet. List one to offer it.';
    }
    return null;
  }

  Widget _note() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    decoration: BoxDecoration(
      color: SwapifyColors.neutral20,
      border: Border.all(color: SwapifyColors.border),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      spacing: 12,
      children: [
        SvgPicture.asset('assets/images/swaps/shield.svg', height: 17),
        const Expanded(
          child: Text(
            'Your item stays available until the swap is accepted.',
            style: TextStyle(
              fontSize: 12,
              height: 16 / 12,
              color: SwapifyColors.neutral90,
            ),
          ),
        ),
      ],
    ),
  );
}

class _PieceOption extends StatelessWidget {
  const _PieceOption({
    required this.piece,
    required this.selected,
    required this.onTap,
  });

  final SwapPiece piece;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    child: GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 100,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 6,
          children: [
            Stack(
              children: [
                SwapPiecePhoto(piece: piece, height: 100, radius: 14),
                if (selected) ...[
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: SwapifyColors.primary,
                          width: 2,
                        ),
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 6,
                    right: 6,
                    child: Container(
                      width: 22,
                      height: 22,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: SwapifyColors.primary,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: SwapifyColors.surface,
                          width: 2,
                        ),
                      ),
                      child: SvgPicture.asset(
                        'assets/images/swaps/check.svg',
                        width: 12,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            Text(
              piece.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                height: 16 / 12,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                color: selected ? SwapifyColors.primary : SwapifyColors.text,
              ),
            ),
            Text(
              'Size ${piece.size}',
              style: const TextStyle(
                fontSize: 10,
                height: 1.2,
                color: SwapifyColors.neutral70,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _ListNewTile extends StatelessWidget {
  const _ListNewTile({required this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: GestureDetector(
      onTap: onTap,
      child: CustomPaint(
        foregroundPainter: const _DashedBorder(),
        child: Container(
          width: 100,
          height: 100,
          decoration: BoxDecoration(
            color: SwapifyColors.neutral30,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 4,
            children: [
              SvgPicture.asset('assets/images/swaps/plus.svg', width: 20),
              const Text(
                'List new',
                style: TextStyle(
                  fontSize: 12,
                  height: 16 / 12,
                  fontWeight: FontWeight.w600,
                  color: SwapifyColors.neutral90,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _DashedBorder extends CustomPainter {
  const _DashedBorder();

  @override
  void paint(Canvas canvas, Size size) {
    final outline = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(.5),
          const Radius.circular(14),
        ),
      );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..color = SwapifyColors.neutral60;
    for (final line in outline.computeMetrics()) {
      for (var start = 0.0; start < line.length; start += 8) {
        canvas.drawPath(line.extractPath(start, start + 4), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorder oldDelegate) => false;
}
