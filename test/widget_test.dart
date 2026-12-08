import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swapify_mobile/core/api/api_client.dart';
import 'package:swapify_mobile/features/catalog/screens/catalog_page.dart';
import 'package:swapify_mobile/core/navigation/navigation_shell.dart';
import 'package:swapify_mobile/core/theme/app_theme.dart';
import 'package:swapify_mobile/features/auth/session_controller.dart';
import 'package:swapify_mobile/features/profile/profile.dart';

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
    expect(find.text('My Wardrobe'), findsOneWidget);
    expect(find.byType(CatalogPage), findsOneWidget);
    await tester.tap(find.text('Profile').last);
    await tester.pumpAndSettle();
    expect(find.text('Alex'), findsOneWidget);
    expect(find.text('@alex'), findsOneWidget);
    expect(find.text('My Preferences'), findsOneWidget);
  });
}
