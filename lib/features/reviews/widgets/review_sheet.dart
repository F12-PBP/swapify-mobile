import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:swapify_mobile/core/api/api_client.dart';
import 'package:swapify_mobile/core/theme/app_theme.dart';
import 'package:swapify_mobile/core/widgets/swapy/mascot_motion.dart';
import 'package:swapify_mobile/features/reviews/review_repository.dart';
import 'package:swapify_mobile/features/swaps/models/swap_request.dart';
import 'package:swapify_mobile/features/swaps/state/swaps_controller.dart';
import 'package:swapify_mobile/features/swaps/widgets/swap_bits.dart';

Future<bool> showReviewFlow(
  BuildContext context, {
  required ApiClient api,
  required SwapRequest swap,
  VoidCallback? onDiscover,
  bool eligible = false,
  String backLabel = 'Back to My Swaps',
}) async {
  if ((!swap.canReview && !eligible) || swap.transactionId == null) {
    return false;
  }
  final submitted = await showSwapSheet<bool>(
    context,
    (_) => ReviewSheet(api: api, swap: swap),
  );
  if (submitted != true || !context.mounted) return submitted == true;
  final discover = await Navigator.of(context).push<bool>(
    MaterialPageRoute(
      builder: (_) =>
          ReviewSuccessPage(partner: swap.partner, backLabel: backLabel),
    ),
  );
  if (discover == true) onDiscover?.call();
  return true;
}

class ReviewSheet extends StatefulWidget {
  const ReviewSheet({super.key, required this.api, required this.swap});
  final ApiClient api;
  final SwapRequest swap;
  @override
  State<ReviewSheet> createState() => _ReviewSheetState();
}

class _ReviewSheetState extends State<ReviewSheet> {
  final _comment = TextEditingController();
  final _tags = <String>{};
  int _rating = 0;
  bool _sending = false;
  String? _error;
  static const _labels = ['On time', 'As described', 'Friendly', 'Well packed'];
  static const _ratingLabels = [
    '',
    'Not great',
    'Could be better',
    'Good swap',
    'Great swap!',
    'Wonderful swap!',
  ];
  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_rating == 0 || _sending) return;
    final comment = [
      if (_tags.isNotEmpty) _labels.where(_tags.contains).join(' · '),
      if (_comment.text.trim().isNotEmpty) _comment.text.trim(),
    ].join('\n');
    if (comment.length > 1000) {
      setState(
        () => _error = 'Your review, including selected tags, must be 1000 characters or fewer.',
      );
      return;
    }
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await ReviewRepository(widget.api).submit(
        transactionId: widget.swap.transactionId!,
        rating: _rating,
        comment: comment,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = swapErrorMessage(error);
          _sending = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => SwapSheetBody(
    children: [
      SwapSheetHeader(
        title: 'How was your swap?',
        subtitle: const Text(
          'Your honest review helps our community swap with confidence.',
          style: TextStyle(fontSize: 14, color: SwapifyColors.muted),
        ),
      ),
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: SwapifyColors.neutral20,
          border: Border.all(color: SwapifyColors.border),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 48,
              child: SwapPiecePhoto(piece: widget.swap.theirPiece, height: 48),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.swap.partner,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${widget.swap.theirPiece.name} ↔ ${widget.swap.myPiece.name}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: SwapifyColors.muted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 1; i <= 5; i++)
                IconButton(
                  tooltip: '$i ${i == 1 ? 'star' : 'stars'}',
                  onPressed: _sending
                      ? null
                      : () => setState(() {
                          _rating = i;
                          _error = null;
                        }),
                  icon: Icon(
                    i <= _rating
                        ? Icons.star_rounded
                        : Icons.star_outline_rounded,
                    size: 36,
                    color: i <= _rating
                        ? const Color(0xFF9E9766)
                        : const Color(0xFFD8D1D1),
                  ),
                ),
            ],
          ),
          if (_rating > 0)
            Text(
              _ratingLabels[_rating],
              style: const TextStyle(
                color: Color(0xFF5C5945),
                fontWeight: FontWeight.w600,
              ),
            ),
        ],
      ),
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final label in _labels)
                ChoiceChip(
                  label: Text(label),
                  selected: _tags.contains(label),
                  showCheckmark: false,
                  selectedColor: SwapifyColors.primary,
                  backgroundColor: Colors.white,
                  shape: const StadiumBorder(),
                  labelStyle: TextStyle(
                    color: _tags.contains(label)
                        ? Colors.white
                        : SwapifyColors.muted,
                  ),
                  onSelected: _sending
                      ? null
                      : (selected) => setState(() {
                          if (selected) {
                            _tags.add(label);
                          } else {
                            _tags.remove(label);
                          }
                        }),
                ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Selected tags will be included in your review.',
            style: TextStyle(fontSize: 11, color: SwapifyColors.muted),
          ),
        ],
      ),
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'A few thoughtful words for ${widget.swap.partner}',
            style: swapSectionLabel,
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _comment,
            enabled: !_sending,
            maxLines: 4,
            maxLength: 1000,
            decoration: InputDecoration(
              hintText: 'What made the exchange special?',
              filled: true,
              fillColor: SwapifyColors.neutral30,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ],
      ),
      if (_error != null) SwapErrorText(_error!),
      FilledButton(
        style: swapFilledButton,
        onPressed: _rating == 0 || _sending ? null : _submit,
        child: Text(_sending ? 'Sharing…' : 'Share my review'),
      ),
    ],
  );
}

class ReviewSuccessPage extends StatelessWidget {
  const ReviewSuccessPage({
    super.key,
    required this.partner,
    this.backLabel = 'Back to My Swaps',
  });
  final String partner;
  final String backLabel;
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: SwapifyColors.primary,
    body: SafeArea(
      child: Column(
        children: [
          Expanded(
            child: Center(
              child: Stack(
                alignment: Alignment.center,
                children: [
                  CustomPaint(
                    size: const Size(320, 320),
                    painter: _OrbitPainter(),
                  ),
                  Container(
                    width: 300,
                    height: 300,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Color(0xff5a0e17),
                    ),
                  ),
                  const MascotCelebration(
                    size: 320,
                    hearts: true,
                    idle: MascotMotionStyle.heartbeat,
                    child: _HeartMascot(),
                  ),
                  const Positioned(
                    top: 22,
                    left: 40,
                    child: Icon(
                      Icons.circle,
                      size: 12,
                      color: Color(0xfff4bd53),
                    ),
                  ),
                  const Positioned(
                    top: 65,
                    right: 28,
                    child: Icon(
                      Icons.favorite,
                      size: 18,
                      color: Color(0xffdd5168),
                    ),
                  ),
                  const Positioned(
                    bottom: 38,
                    left: 25,
                    child: Icon(Icons.star, size: 14, color: Color(0xffb5c7a2)),
                  ),
                  const Positioned(
                    bottom: 26,
                    right: 35,
                    child: Icon(
                      Icons.circle,
                      size: 13,
                      color: Color(0xfff4ce87),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: Column(
              children: [
                Text(
                  'Thanks for the kind words!',
                  textAlign: TextAlign.center,
                  style: swapHeading(
                    30,
                    lineHeight: 36,
                    color: SwapifyColors.primary,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Your review helps $partner and the whole community swap with confidence.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: SwapifyColors.muted),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: swapFilledButton,
                    onPressed: () => Navigator.pop(context, false),
                    child: Text(backLabel),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    style: swapOutlinedButton,
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text('Discover more pieces'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _HeartMascot extends StatelessWidget {
  const _HeartMascot();
  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    'assets/images/reviews/mascot_heart.svg',
    width: 210,
    height: 220,
  );
}

class _OrbitPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xffb55a62)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final rect = Offset.zero & size;
    for (var i = 0; i < 72; i++) {
      canvas.drawArc(
        rect.deflate(2),
        i * math.pi / 36,
        math.pi / 72,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
