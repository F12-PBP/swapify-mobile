import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:swapify_mobile/core/motion/app_motion.dart';
import 'package:swapify_mobile/core/theme/app_theme.dart';
import 'package:swapify_mobile/core/widgets/swapy/mascot_motion.dart';
import 'package:swapify_mobile/features/swaps/models/swap_request.dart';
import 'package:swapify_mobile/features/swaps/widgets/swap_bits.dart';

/// The maroon header: title or search field, mascot, and the two tabs.
class SwapsHeader extends StatelessWidget {
  const SwapsHeader({
    super.key,
    required this.role,
    required this.counts,
    required this.onRoleChanged,
    required this.searching,
    required this.searchController,
    required this.onSearchChanged,
    required this.onToggleSearch,
  });

  final SwapRole role;
  final Map<SwapRole, int> counts;
  final ValueChanged<SwapRole> onRoleChanged;
  final bool searching;
  final TextEditingController searchController;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onToggleSearch;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
    child: ColoredBox(
      color: SwapifyColors.primary,
      child: Padding(
        padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Stack(
              // The header's own rounded shape does the clipping.
              clipBehavior: Clip.none,
              children: [
                const Positioned(
                  top: -40,
                  right: -50,
                  child: CircleAvatar(
                    radius: 100,
                    backgroundColor: SwapifyColors.primaryDark,
                  ),
                ),
                Positioned(
                  top: 40.4,
                  right: 11.6,
                  child: MascotMotion(
                    style: MascotMotionStyle.glide,
                    child: SvgPicture.asset(
                      'assets/images/swaps/mascot_cart.svg',
                      width: 130,
                      height: 140,
                      excludeFromSemantics: true,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _titleRow(),
                      const SizedBox(height: 6),
                      const SizedBox(
                        width: 220,
                        child: Text(
                          'From the first hello to a happy handover, follow '
                          'every swap here.',
                          style: TextStyle(
                            fontSize: 14,
                            height: 20 / 14,
                            color: SwapifyColors.primarySoft,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      _tabs(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Widget _titleRow() => Row(
    children: [
      Expanded(
        child: searching
            ? Padding(
                padding: const EdgeInsets.only(right: 8),
                child: SizedBox(
                  height: 40,
                  child: TextField(
                    controller: searchController,
                    onChanged: onSearchChanged,
                    autofocus: true,
                    textInputAction: TextInputAction.search,
                    textAlignVertical: TextAlignVertical.center,
                    style: const TextStyle(
                      fontSize: 14,
                      color: SwapifyColors.text,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Search a piece or person',
                      hintStyle: const TextStyle(color: SwapifyColors.muted),
                      filled: true,
                      fillColor: SwapifyColors.surface,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(20),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
              )
            : Semantics(
                header: true,
                child: Text(
                  'My Swaps',
                  style: swapHeading(
                    30,
                    lineHeight: 36,
                    color: SwapifyColors.surface,
                  ),
                ),
              ),
      ),
      IconButton(
        onPressed: onToggleSearch,
        tooltip: searching ? 'Close search' : 'Search swaps',
        style: IconButton.styleFrom(
          backgroundColor: Colors.white.withValues(alpha: .16),
          fixedSize: const Size.square(40),
          minimumSize: const Size.square(40),
          padding: EdgeInsets.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        icon: searching
            ? const Icon(Icons.close_rounded, size: 20, color: Colors.white)
            : SvgPicture.asset('assets/images/swaps/search.svg', width: 17),
      ),
    ],
  );

  Widget _tabs() => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: SwapifyColors.primaryDark,
      borderRadius: BorderRadius.circular(24),
    ),
    child: Stack(
      children: [
        Positioned.fill(
          child: LayoutBuilder(
            builder: (context, constraints) => AnimatedAlign(
              duration: AppMotion.duration(context, AppMotion.quick),
              curve: AppMotion.curve,
              alignment: role == SwapRole.received
                  ? Alignment.centerLeft
                  : Alignment.centerRight,
              child: Container(
                width: (constraints.maxWidth - 4) / 2,
                decoration: BoxDecoration(
                  color: SwapifyColors.surface,
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ),
          ),
        ),
        Row(
          spacing: 4,
          children: [
            for (final value in SwapRole.values)
              Expanded(
                child: _Tab(
                  label: value.label,
                  count: counts[value],
                  selected: value == role,
                  onTap: () => onRoleChanged(value),
                ),
              ),
          ],
        ),
      ],
    ),
  );
}

class _Tab extends StatelessWidget {
  const _Tab({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int? count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    child: GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: AppMotion.duration(context, AppMotion.quick),
        curve: AppMotion.curve,
        height: 40,
        decoration: BoxDecoration(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 6,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 14,
                height: 20 / 14,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                color: selected ? SwapifyColors.primary : SwapifyColors.surface,
              ),
            ),
            if (count != null)
              Container(
                height: 20,
                constraints: const BoxConstraints(minWidth: 20),
                padding: const EdgeInsets.symmetric(horizontal: 5),
                decoration: BoxDecoration(
                  color: selected
                      ? SwapifyColors.primary
                      : Colors.white.withValues(alpha: .22),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Center(
                  widthFactor: 1,
                  child: Text(
                    '$count',
                    style: const TextStyle(
                      fontSize: 10,
                      height: 1.2,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}
