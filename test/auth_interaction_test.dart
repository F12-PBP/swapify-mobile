import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:swapify_mobile/core/api/api_client.dart';
import 'package:swapify_mobile/core/theme/app_theme.dart';
import 'package:swapify_mobile/features/auth/auth_page.dart';
import 'package:swapify_mobile/features/auth/session_controller.dart';

class AuthTestSession extends SessionController {
  AuthTestSession()
    : super(
        ApiClient(client: MockClient((_) async => http.Response('{}', 200))),
      );

  @override
  Future<void> login(String username, String password) async {
    throw ApiException(400, 'Invalid username or password.');
  }
}

void main() {
  testWidgets(
    'auth headers match, links stay below buttons, back opens welcome',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final session = AuthTestSession();
      addTearDown(session.dispose);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: AuthPage(session: session),
        ),
      );
      await tester.tap(find.text('I already have an account'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Back to welcome'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('New to Swapify?  Create an account')).dy,
        greaterThan(
          tester.getBottomLeft(find.widgetWithText(FilledButton, 'Sign in')).dy,
        ),
      );
      await tester.tap(find.text('New to Swapify?  Create an account'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Back to welcome'), findsOneWidget);
      expect(
        tester
            .getTopLeft(find.text('Already part of the community?  Sign in'))
            .dy,
        greaterThan(
          tester
              .getBottomLeft(
                find.widgetWithText(FilledButton, 'Create account'),
              )
              .dy,
        ),
      );
      await tester.tap(find.byTooltip('Back to welcome'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Your next favourite.'), findsOneWidget);
    },
  );

  testWidgets('auth screens fit a narrow phone', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final session = AuthTestSession();
    addTearDown(session.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: AuthPage(session: session),
      ),
    );
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text('I already have an account'));
    await tester.tap(find.text('I already have an account'));
    await tester.pumpAndSettle();
    expect(find.text('Username'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text('New to Swapify?  Create an account'));
    await tester.tap(find.text('New to Swapify?  Create an account'));
    await tester.pumpAndSettle();
    expect(find.text('Confirm Password'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('validation and backend errors provide styled feedback', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final session = AuthTestSession();
    addTearDown(session.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: AuthPage(session: session),
      ),
    );
    await tester.tap(find.text('I already have an account'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.text('This field is required.'), findsNWidgets(2));
    expect(find.text('Please check the highlighted fields.'), findsOneWidget);
    expect(find.byIcon(Icons.error_outline_rounded), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).at(0), 'alex');
    await tester.enterText(find.byType(TextFormField).at(1), 'password');
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('Invalid username or password.'), findsWidgets);
    expect(find.byType(SnackBar), findsOneWidget);
  });
}
