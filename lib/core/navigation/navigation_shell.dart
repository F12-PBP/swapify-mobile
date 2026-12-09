import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../motion/app_motion.dart';

import 'package:swapify_mobile/features/auth/session_controller.dart';

import 'package:swapify_mobile/features/catalog/screens/catalog_page.dart';
import 'package:swapify_mobile/features/chat/screens/chat_page.dart';
import 'package:swapify_mobile/features/profile/screens/profile_page.dart';
import 'package:swapify_mobile/features/swaps/screens/swaps_page.dart';
import 'package:swapify_mobile/features/transactions/screens/transactions_page.dart';
import 'package:swapify_mobile/core/theme/app_theme.dart';

class NavigationShell extends StatefulWidget {
  const NavigationShell({super.key, required this.session});

  final SessionController session;

  @override
  State<NavigationShell> createState() => _NavigationShellState();
}

class _NavigationShellState extends State<NavigationShell> {
  static const _swapsIndex = 1;
  static const _activityIndex = 2;

  int _selectedIndex = 0;

  late final _pages = <Widget>[
    CatalogPage(
      api: widget.session.api,
      locationLabelBuilder: () => widget.session.profile?.city,
      onUpdateLocation: () => setState(() => _selectedIndex = 4),
    ),
    SwapsPage(
      api: widget.session.api,
      onOpenActivity: () => setState(() => _selectedIndex = _activityIndex),
    ),
    const TransactionsPage(),
    ChatPage(api: widget.session.api),
    ProfilePage(session: widget.session),
  ];

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: _selectedIndex == 0 || _selectedIndex == _swapsIndex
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
                            top: index != 0 && index != _swapsIndex,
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
        bottomNavigationBar: SizedBox(
          height: 80,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 390),
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  border: Border(top: BorderSide(color: SwapifyColors.border)),
                ),
                child: NavigationBar(
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: (index) =>
                      setState(() => _selectedIndex = index),
                  destinations: const [
                    NavigationDestination(
                      icon: Icon(Icons.checkroom_outlined),
                      selectedIcon: Icon(Icons.checkroom),
                      label: 'Wardrobe',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.swap_horiz_outlined),
                      selectedIcon: Icon(Icons.swap_horiz),
                      label: 'Swaps',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.local_shipping_outlined),
                      selectedIcon: Icon(Icons.local_shipping),
                      label: 'Activity',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.chat_bubble_outline),
                      selectedIcon: Icon(Icons.chat_bubble),
                      label: 'Chat',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.person_outline),
                      selectedIcon: Icon(Icons.person),
                      label: 'Profile',
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
