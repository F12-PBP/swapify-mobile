import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:swapify_mobile/core/api/api_client.dart';
import 'package:swapify_mobile/features/catalog/screens/catalog_page.dart';
import 'package:swapify_mobile/features/auth/auth_page.dart';
import 'package:swapify_mobile/core/motion/app_motion.dart';
import 'package:swapify_mobile/features/auth/session_controller.dart';
import 'package:swapify_mobile/features/auth/session_gate.dart';
import 'package:swapify_mobile/features/catalog/screens/clothing_form_page.dart';
import 'package:swapify_mobile/features/profile/profile.dart';

class SessionForMotionTest extends SessionController {
  SessionForMotionTest()
    : super(
        ApiClient(client: MockClient((_) async => http.Response('[]', 200))),
      );
  @override
  Future<void> initialize() async {
    loading = false;
    notifyListeners();
  }

  void setProfile({required bool completed}) {
    profile = Profile.fromJson({
      'username': 'alex',
      'display_name': 'Alex',
      'onboarding_completed': completed,
    });
    notifyListeners();
  }

  @override
  Future<void> logout() async {
    profile = null;
    notifyListeners();
  }
}

void main() {
  testWidgets('session transitions keep onboarding, home and sign out usable', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final session = SessionForMotionTest();
    addTearDown(session.dispose);
    await tester.pumpWidget(
      MotionSettings(
        child: MaterialApp(home: SessionGate(session: session)),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
    expect(
      find.descendant(
        of: find.byType(WelcomePage),
        matching: find.text('Your next favourite.'),
      ),
      findsOneWidget,
    );
    session.setProfile(completed: false);
    await tester.pumpAndSettle();
    expect(find.text('First, a little hello.'), findsOneWidget);
    session.setProfile(completed: true);
    await tester.pumpAndSettle();
    expect(
      find.textContaining('A fresh start looks good on you'),
      findsOneWidget,
    );
    await tester.ensureVisible(find.text('Find my next favourite'));
    await tester.tap(find.text('Find my next favourite'));
    await tester.pumpAndSettle();
    expect(find.byType(CatalogPage), findsOneWidget);
    await session.logout();
    await tester.pump(const Duration(milliseconds: 500));
    expect(
      find.descendant(
        of: find.byType(WelcomePage),
        matching: find.text('Your next favourite.'),
      ),
      findsOneWidget,
    );
  });
  testWidgets('onboarding completion can open the listing form', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final session = SessionForMotionTest();
    addTearDown(session.dispose);
    await tester.pumpWidget(MaterialApp(home: SessionGate(session: session)));
    await tester.pump();
    session.setProfile(completed: false);
    await tester.pumpAndSettle();
    session.setProfile(completed: true);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('List my first piece'));
    await tester.tap(find.text('List my first piece'));
    await tester.pumpAndSettle();
    expect(find.byType(ClothingFormPage), findsOneWidget);
  });
}
