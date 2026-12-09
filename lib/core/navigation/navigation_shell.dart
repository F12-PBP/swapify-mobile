import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../motion/app_motion.dart';
import '../theme/app_theme.dart';
import '../../features/auth/session_controller.dart';
import '../../features/catalog/screens/catalog_page.dart';
import '../../features/chat/screens/chat_page.dart';
import '../../features/profile/screens/profile_page.dart';
import '../../features/profile/profile_forms.dart';
import '../../features/swaps/screens/swaps_page.dart';

class NavigationShell extends StatefulWidget {
  const NavigationShell({super.key, required this.session});

  final SessionController session;

  @override
  State<NavigationShell> createState() => _NavigationShellState();
}

class _NavigationShellState extends State<NavigationShell> {
  static const _swapsIndex = 1;
  static const _chatIndex = 2;
  static const _profileIndex = 3;
  final _catalogKey = GlobalKey<CatalogPageState>();
  final _swapsKey = GlobalKey<SwapsPageState>();
  int _selectedIndex = 0;

  late final _pages = <Widget>[
    CatalogPage(
      key: _catalogKey,
      api: widget.session.api,
      initialPublicView: true,
      showViewToggle: false,
      locationLabelBuilder: () => widget.session.profile?.city,
      onUpdateLocation: _editLocation,
      onSwapProposed: () {
        _swapsKey.currentState?.showSent();
        setState(() => _selectedIndex = _swapsIndex);
      },
      onViewWardrobe: _openWardrobe,
      onOpenProfile: () => setState(() => _selectedIndex = _profileIndex),
      profileNameBuilder: () => widget.session.profile?.displayName,
      profilePhotoBuilder: () => widget.session.profile?.photoUrl,
    ),
    SwapsPage(
      key: _swapsKey,
      api: widget.session.api,
      onDiscover: () => setState(() => _selectedIndex = 0),
    ),
    ChatPage(
      api: widget.session.api,
      onDiscover: () => setState(() => _selectedIndex = 0),
    ),
    ProfilePage(session: widget.session, onOpenWardrobe: _openWardrobe),
  ];

  Future<void> _editLocation() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(title: const Text('Edit location')),
          body: ProfileForm(session: widget.session, mode: FormMode.location),
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  void _openWardrobe() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (routeContext) => CatalogPage(
          api: widget.session.api,
          locationLabelBuilder: () => widget.session.profile?.city,
          onBack: () => Navigator.of(routeContext).pop(),
          onUpdateLocation: () {
            Navigator.of(routeContext).pop();
            _editLocation();
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value:
          _selectedIndex == 0 ||
              _selectedIndex == _swapsIndex ||
              _selectedIndex == _chatIndex ||
              _selectedIndex == _profileIndex
          ? SystemUiOverlayStyle.light.copyWith(
              statusBarColor: SwapifyColors.primary,
            )
          : SystemUiOverlayStyle.dark,
      child: Scaffold(
        body: SafeArea(
          top: false,
          child: Stack(
            fit: StackFit.expand,
            children: [
              for (var index = 0; index < _pages.length; index++)
                IgnorePointer(
                  ignoring: index != _selectedIndex,
                  child: ExcludeSemantics(
                    excluding: index != _selectedIndex,
                    child: AnimatedSlide(
                      offset: Offset(
                        index == _selectedIndex
                            ? 0
                            : (index < _selectedIndex ? -.16 : .16),
                        0,
                      ),
                      duration: AppMotion.duration(
                        context,
                        AppMotion.transition,
                      ),
                      curve: AppMotion.curve,
                      child: AnimatedOpacity(
                        opacity: index == _selectedIndex ? 1 : 0,
                        duration: AppMotion.duration(
                          context,
                          AppMotion.transition,
                        ),
                        curve: AppMotion.curve,
                        child: TickerMode(
                          enabled: index == _selectedIndex,
                          child: SafeArea(
                            top:
                                index != 0 &&
                                index != _swapsIndex &&
                                index != _chatIndex &&
                                index != _profileIndex,
                            child: _pages[index],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        bottomNavigationBar: _BottomBar(
          selectedIndex: _selectedIndex,
          onSelect: (index) => setState(() => _selectedIndex = index),
          onAdd: () => _catalogKey.currentState?.openAddItem(),
        ),
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.selectedIndex,
    required this.onSelect,
    required this.onAdd,
  });
  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: Colors.white,
      border: Border(top: BorderSide(color: SwapifyColors.border)),
      boxShadow: [
        BoxShadow(
          color: Color(0x0d450a12),
          blurRadius: 8,
          offset: Offset(0, -4),
        ),
      ],
    ),
    child: SafeArea(
      top: false,
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 390),
          child: SizedBox(
            height: 70,
            child: Row(
              children: [
                _tab(0, 'Discover', 'discover'),
                _tab(1, 'My Swaps', 'swaps'),
                Expanded(
                  child: Center(
                    child: Semantics(
                      button: true,
                      label: 'Add a clothing item',
                      child: Material(
                        color: SwapifyColors.primary,
                        shape: const CircleBorder(),
                        elevation: 6,
                        shadowColor: const Color(0x40450a12),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: onAdd,
                          child: SizedBox.square(
                            dimension: 52,
                            child: Center(
                              child: SvgPicture.asset(
                                'assets/images/navigation/add.svg',
                                width: 26,
                                height: 26,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                _tab(2, 'Messages', 'messages'),
                _tab(3, 'Profile', 'profile'),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Widget _tab(int index, String label, String icon) {
    final selected = index == selectedIndex;
    final color = selected ? SwapifyColors.primary : const Color(0xff988385);
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: InkWell(
          onTap: () => onSelect(index),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                height: 30,
                child: Center(
                  child: SvgPicture.asset(
                    'assets/images/navigation/$icon.svg',
                    width: 22,
                    height: 22,
                    colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  height: 16 / 12,
                  color: color,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
