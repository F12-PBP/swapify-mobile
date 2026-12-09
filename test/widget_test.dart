import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swapify_mobile/core/api/api_client.dart';
import 'package:swapify_mobile/features/catalog/screens/catalog_page.dart';
import 'package:swapify_mobile/features/catalog/screens/clothing_form_page.dart';
import 'package:swapify_mobile/core/navigation/navigation_shell.dart';
import 'package:swapify_mobile/core/theme/app_theme.dart';
import 'package:swapify_mobile/features/auth/session_controller.dart';
import 'package:swapify_mobile/features/profile/profile.dart';
import 'package:swapify_mobile/features/profile/screens/profile_page.dart';

void main() {
  testWidgets('navigation shows the current profile', (tester) async {
    final session = SessionController(
      ApiClient(
        client: MockClient(
          (request) async => http.Response(
            '{"count":0,"next":null,"results":[]}',
            200,
            headers: {'content-type': 'application/json'},
          ),
        ),
      ),
    );
    session.profile = Profile.fromJson({
      'username': 'alex',
      'display_name': 'Alex',
      'onboarding_completed': true,
    });
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: NavigationShell(session: session),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Discover'), findsWidgets);
    expect(find.text('My Swaps'), findsWidgets);
    expect(find.text('Messages'), findsWidgets);
    expect(find.text('Activity'), findsNothing);
    expect(find.byType(CatalogPage), findsOneWidget);
    final start = tester.getTopLeft(find.byType(ProfilePage)).dx;
    await tester.tap(find.text('Profile').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    final midway = tester.getTopLeft(find.byType(ProfilePage)).dx;
    expect(midway, lessThan(start));
    expect(midway, greaterThan(0));
    await tester.pumpAndSettle();
    expect(find.text('Alex'), findsOneWidget);
    expect(find.text('@alex'), findsOneWidget);
    expect(find.text('My Preferences'), findsOneWidget);
    final scrollable = find
        .descendant(
          of: find.byType(ProfilePage),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.drag(scrollable, const Offset(0, -450));
    await tester.pumpAndSettle();
    final before = tester.state<ScrollableState>(scrollable).position.pixels;
    expect(before, greaterThan(0));
    await tester.tap(find.text('Discover').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Profile').last);
    await tester.pumpAndSettle();
    expect(tester.state<ScrollableState>(scrollable).position.pixels, before);
    await tester.drag(scrollable, const Offset(0, 600));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('See My Wardrobe'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('See My Wardrobe'));
    await tester.pumpAndSettle();
    expect(find.text('My Wardrobe'), findsOneWidget);
    await tester.tap(find.byTooltip('Back to profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Edit profile'));
    await tester.pumpAndSettle();
    expect(find.text('Display Name'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Add a clothing item'));
    await tester.pumpAndSettle();
    expect(find.byType(ClothingFormPage), findsOneWidget);
  });
  testWidgets('bottom navigation fits a narrow phone', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final api = ApiClient(
      client: MockClient(
        (_) async => http.Response('{"count":0,"next":null,"results":[]}', 200),
      ),
    );
    final session = SessionController(api);
    session.profile = Profile.fromJson({
      'username': 'alex',
      'display_name': 'Alex',
      'onboarding_completed': true,
    });
    addTearDown(session.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: NavigationShell(session: session),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('My Swaps'), findsWidgets);
    expect(find.text('Messages'), findsWidgets);
    expect(find.bySemanticsLabel('Add a clothing item'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
