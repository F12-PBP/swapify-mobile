import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:swapify_mobile/core/api/api_client.dart';
import 'package:swapify_mobile/features/auth/session_controller.dart';
import 'package:swapify_mobile/features/profile/profile.dart';
import 'package:swapify_mobile/features/profile/screens/profile_page.dart';

void main() {
  testWidgets('profile displays real review data and opens the review list', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final api = ApiClient(
      client: MockClient((request) async {
        expect(request.url.path, '/api/v1/profiles/alex/reviews/');
        return http.Response(
          jsonEncode([
            {
              'author': 'sam',
              'rating': 5,
              'comment': 'Great swap',
              'created_at': '2026-01-03T00:00:00Z',
            },
            {
              'author': 'kim',
              'rating': 3,
              'comment': 'Thank you',
              'created_at': '2026-01-02T00:00:00Z',
            },
          ]),
          200,
        );
      }),
    );
    final session = SessionController(api);
    session.profile = Profile.fromJson({
      'username': 'alex',
      'display_name': 'Alex',
      'city': 'Depok',
      'province': 'West Java',
      'preferences': ['tops'],
      'onboarding_completed': true,
    });
    addTearDown(session.dispose);
    await tester.pumpWidget(MaterialApp(home: ProfilePage(session: session)));
    await tester.pumpAndSettle();
    expect(find.text('Alex'), findsOneWidget);
    expect(find.text('Depok, West Java'), findsWidgets);
    expect(find.text('Rating (2)'), findsOneWidget);
    await tester.ensureVisible(find.text('Great swap'));
    expect(find.text('★ 4.0/5 (2)'), findsOneWidget);
    await tester.ensureVisible(find.text('See all reviews'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('See all reviews'));
    await tester.pumpAndSettle();
    expect(find.text('Great swap'), findsOneWidget);
    expect(find.text('Thank you'), findsOneWidget);
  });
}
