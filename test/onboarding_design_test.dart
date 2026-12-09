import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image_picker/image_picker.dart';
import 'package:swapify_mobile/core/api/api_client.dart';
import 'package:swapify_mobile/features/catalog/screens/catalog_page.dart';
import 'package:swapify_mobile/features/auth/auth_page.dart';
import 'package:swapify_mobile/features/auth/session_controller.dart';
import 'package:swapify_mobile/features/profile/profile.dart';
import 'package:swapify_mobile/features/profile/profile_forms.dart';

class PhotoFile extends XFile {
  PhotoFile(this.bytes) : super('photo.png');
  final Uint8List bytes;
  @override
  String get name => 'photo.png';
  @override
  Future<int> length() async => bytes.length;
  @override
  Future<Uint8List> readAsBytes() async => bytes;
}

class FakeSession extends SessionController {
  FakeSession()
    : super(
        ApiClient(
          client: MockClient(
            (request) async => http.Response(
              '{"count":0,"next":null,"results":[]}',
              200,
              headers: {'content-type': 'application/json'},
            ),
          ),
        ),
      ) {
    profile = Profile.fromJson({'username': 'alex', 'display_name': 'Alex'});
  }
  final List<int> savedSteps = [];
  XFile? savedPhoto;
  @override
  Future<void> onboard(
    int step,
    Map<String, dynamic> data, {
    XFile? photo,
  }) async {
    savedSteps.add(step);
    savedPhoto = photo;
  }
}

void main() {
  testWidgets('welcome opens sign in and registration', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final session = FakeSession();
    addTearDown(session.dispose);
    await tester.pumpWidget(MaterialApp(home: AuthPage(session: session)));
    expect(find.text('Your next favourite.'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (w) =>
            w is Image &&
            w.image is AssetImage &&
            (w.image as AssetImage).assetName.endsWith('welcome_mascot.png'),
      ),
      findsWidgets,
    );
    expect(
      find.textContaining('A community of thoughtful swappers'),
      findsNothing,
    );
    await tester.tap(find.text('Explore'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Good finds. Great new beginnings.'), findsOneWidget);
    expect(find.text('No pieces to discover yet'), findsOneWidget);
    expect(find.byType(CatalogPage), findsOneWidget);
    expect(
      tester.widget<CatalogPage>(find.byType(CatalogPage)).initialPublicView,
      isTrue,
    );
    await tester.pageBack();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.ensureVisible(find.text('I already have an account'));
    await tester.tap(find.text('I already have an account'));
    await tester.pumpAndSettle();
    expect(find.text('Hello again.'), findsOneWidget);
    expect(find.text('Username'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).first, 'alex');
    await tester.tap(find.text('New to Swapify?  Create an account'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome, swapper!'), findsOneWidget);
    expect(
      tester
          .widget<TextFormField>(find.byType(TextFormField).at(1))
          .controller
          ?.text,
      'alex',
    );
    expect(find.text('Confirm Password'), findsOneWidget);
  });

  testWidgets('welcome mascot hops and respects reduced motion', (
    tester,
  ) async {
    final session = FakeSession();
    addTearDown(session.dispose);
    Widget app(bool reduced) => MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reduced),
        child: AuthPage(session: session),
      ),
    );
    final mascot = find
        .byWidgetPredicate(
          (widget) =>
              widget is Image &&
              widget.image is AssetImage &&
              (widget.image as AssetImage).assetName.endsWith(
                'welcome_mascot.png',
              ),
        )
        .last;
    await tester.pumpWidget(app(false));
    await tester.pump();
    final start = tester.getTopLeft(mascot).dy;
    await tester.pump(const Duration(milliseconds: 608));
    expect(tester.getTopLeft(mascot).dy, lessThan(start));
    await tester.pumpWidget(app(true));
    await tester.pump();
    final still = tester.getTopLeft(mascot).dy;
    await tester.pump(const Duration(milliseconds: 608));
    expect(tester.getTopLeft(mascot).dy, still);
  });

  testWidgets('selected photo appears before onboarding is submitted', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final session = FakeSession();
    addTearDown(session.dispose);
    final bytes = (await rootBundle.load('assets/images/onboarding/knit.png'))
        .buffer
        .asUint8List();
    final selected = PhotoFile(bytes);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ProfileForm(
            session: session,
            mode: FormMode.details,
            onboardingStep: 1,
            pickImage: () async => selected,
            onSaved: () {},
          ),
        ),
      ),
    );
    expect(find.text('Add a profile photo'), findsOneWidget);
    await tester.tap(find.text('Add a profile photo'));
    await tester.pumpAndSettle();
    expect(find.text('Photo selected'), findsOneWidget);
    final preview = find.byWidgetPredicate(
      (widget) => widget is Image && widget.image is MemoryImage,
    );
    expect(tester.getSize(preview), const Size(72, 72));

    expect(
      find.byWidgetPredicate(
        (widget) => widget is Image && widget.image is MemoryImage,
      ),
      findsOneWidget,
    );
    await tester.ensureVisible(find.text('Next'));
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(session.savedPhoto, same(selected));
  });

  testWidgets('style choices fit a narrow phone', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final session = FakeSession();
    addTearDown(session.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ProfileForm(
            session: session,
            mode: FormMode.preferences,
            onboardingStep: 3,
          ),
        ),
      ),
    );
    expect(find.text('Accessories'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('onboarding saves each step and can return to previous step', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final session = FakeSession();
    addTearDown(session.dispose);
    await tester.pumpWidget(
      MaterialApp(home: OnboardingPage(session: session)),
    );
    expect(find.text('First, a little hello.'), findsOneWidget);
    final headerPosition = tester.getTopLeft(find.text('Sign out'));
    final progressPosition = tester.getTopLeft(find.text('Step 1 of 3'));
    await tester.ensureVisible(find.text('Next'));
    await tester.tap(find.text('Next'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    expect(tester.getTopLeft(find.text('Sign out')), headerPosition);
    expect(tester.getTopLeft(find.text('Step 2 of 3')), progressPosition);
    final position = tester
        .widget<PageView>(find.byType(PageView))
        .controller!
        .position;
    expect(position.pixels, greaterThan(0));
    expect(position.pixels, lessThan(position.viewportDimension));
    await tester.pumpAndSettle();
    expect(session.savedSteps, [1]);
    expect(find.text('Good finds, closer to home.'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).at(1), 'Depok');
    await tester.ensureVisible(find.text('Back'));
    await tester.tap(find.text('Back'));
    await tester.pumpAndSettle();
    expect(find.text('First, a little hello.'), findsOneWidget);
    await tester.ensureVisible(find.text('Next'));
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    expect(
      tester.widget<TextFormField>(fields.at(1)).controller!.text,
      'Depok',
    );
    await tester.enterText(fields.at(2), 'West Java');
    await tester.tap(find.byType(Checkbox));
    await tester.ensureVisible(find.text('Next'));
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(session.savedSteps, [1, 1, 2]);
    expect(find.text('What feels like you?'), findsOneWidget);
    await tester.tap(find.text('Tops'));
    await tester.pump();
    expect(
      find.text('1 selected — you can change these later.'),
      findsOneWidget,
    );
    await tester.ensureVisible(find.text('Finish'));
    await tester.tap(find.text('Finish'));
    await tester.pumpAndSettle();
    expect(session.savedSteps, [1, 1, 2, 3]);
  });
}
