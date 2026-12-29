import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:smart_plant_companion/data/models/garden_photo.dart';
import 'package:smart_plant_companion/data/models/session_exception.dart';
import 'package:smart_plant_companion/data/services/session_service.dart';
import 'package:smart_plant_companion/l10n/app_localizations.dart';
import 'package:smart_plant_companion/platform/session_api.dart';
import 'package:smart_plant_companion/platform/garden_photo_picker.dart';
import 'package:smart_plant_companion/screens/auth/authentication_gate.dart';
import 'package:smart_plant_companion/screens/garden/private_photo_journal_view.dart';

import 'authentication_gate_test.dart' show FakeTelegram, accepted;

const entry = 'f0000000-0000-4000-8000-000000000001',
    photoId = 'f0000000-0000-4000-8000-000000000002';
Map<String, dynamic> photoJson({String caption = ''}) => {
  'photo_id': photoId,
  'caption': caption,
  'mime_type': 'image/png',
  'created_at': '2026-12-16T00:00:00Z',
  'taken_at': null,
};
Widget app(Widget child) => MaterialApp(
  locale: const Locale('en'),
  supportedLocales: AppLocalizations.supportedLocales,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  home: child,
);
void main() {
  late Uint8List png;
  setUpAll(() async {
    png = await File('assets/capstone_ui/leaf.png').readAsBytes();
  });
  testWidgets('over-limit accounts can view older photos but cannot add more', (
    tester,
  ) async {
    final photo = GardenPhoto.fromJson(photoJson());
    final page = GardenPhotoPage.fromJson({
      'photos': [photoJson()],
      'next_offset': null,
      'usage': {
        'entry_count': 11,
        'account_count': 55,
        'bytes': 26 * 1024 * 1024,
      },
    });
    await tester.pumpWidget(
      app(
        PrivatePhotoJournalView(
          entryId: entry,
          name: 'Test pot',
          load: (_) async => page,
          image: (_) async => (photo: photo, bytes: png),
          upload: (_) async => fail('should not upload'),
          remove: (_, _) async {},
          pick: () async => null,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('11/10 photos'), findsOneWidget);
    expect(
      tester
          .widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator))
          .value,
      1,
    );
    expect(
      tester
          .widget<OutlinedButton>(
            find.widgetWithText(OutlinedButton, 'Add photo'),
          )
          .onPressed,
      isNull,
    );
    await tester.scrollUntilVisible(find.text('Open photo'), 160);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open photo'));
    await tester.pumpAndSettle();
    expect(find.text('Delete photo?'), findsOneWidget);
  });

  testWidgets('rate refusal leaves a visible reason and an editable preview', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(
        PrivatePhotoUploadEditor(
          entryId: entry,
          name: 'Test pot',
          pick: () async => (bytes: png, mimeType: 'image/png'),
          save: (_) async => throw const SessionException(
            'photo_minute_limit',
            statusCode: 429,
          ),
          onSaved: () => fail('quota refusal'),
          onBack: () {},
          onAccessError: () => fail('still signed in'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Choose a garden photo').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Upload photo'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('5 uploads per minute').hitTestable(),
      findsOneWidget,
    );
    expect(
      tester.widget<TextField>(find.byType(TextField).first).enabled,
      isTrue,
    );
    expect(find.byType(PrivatePhotoPixels), findsOneWidget);
  });

  for (final (background, lateResult, revoked) in [
    (false, false, false),
    (false, false, true),
    (true, false, false),
    (true, true, false),
    (true, false, true),
  ]) {
    testWidgets(
      'photo picker hides its draft through recheck '
      '(background: $background, result after resume: $lateResult, revoked: $revoked)',
      (tester) async {
        final pending = Completer<http.Response>();
        final picked = Completer<PickedGardenPhoto?>();
        final saves = <GardenPhotoUpload>[];
        final session = SessionService(
          api: SessionApi(
            client: MockClient((request) async {
              if (request.url.path.endsWith('/telegram-auth')) {
                return accepted();
              }
              return pending.future;
            }),
          ),
        );
        addTearDown(session.dispose);
        await tester.pumpWidget(
          app(
            AuthenticationGate(
              session: session,
              telegram: FakeTelegram('synthetic launch'),
              onOpenTelegram: () {},
              onBrowseLibrary: () {},
              authenticatedBuilder: (_, _, _) => PrivatePhotoJournalView(
                entryId: entry,
                name: 'Owner A',
                load: (_) async => GardenPhotoPage([], null),
                image: (_) async => throw StateError('No saved photo'),
                upload: (operation) async => saves.add(operation),
                remove: (_, _) async {},
                pick: () => picked.future,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Add photo'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Choose a garden photo').last);
        Future<void> hiddenDuring(AppLifecycleState state) async {
          tester.binding.handleAppLifecycleStateChanged(state);
          await tester.pump();
          expect(find.text('Owner A'), findsNothing);
          expect(find.byType(PrivatePhotoPixels), findsNothing);
          expect(saves, isEmpty);
        }

        await hiddenDuring(AppLifecycleState.inactive);
        if (background) {
          await hiddenDuring(AppLifecycleState.hidden);
          await hiddenDuring(AppLifecycleState.paused);
          await hiddenDuring(AppLifecycleState.hidden);
        }
        if (!lateResult) {
          picked.complete((bytes: png, mimeType: 'image/png'));
          await tester.pump();
        }
        if (background) await hiddenDuring(AppLifecycleState.inactive);
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pump();
        expect(find.text('Owner A'), findsNothing);
        pending.complete(
          revoked
              ? http.Response('{"error":"invalid_session"}', 401)
              : http.Response(
                  jsonEncode({
                    'user_id': '12345678-1234-1234-1234-123456789abc',
                    'expires_at': DateTime.now()
                        .toUtc()
                        .add(const Duration(hours: 1))
                        .toIso8601String(),
                  }),
                  200,
                ),
        );
        await tester.pumpAndSettle();
        if (lateResult) {
          picked.complete((bytes: png, mimeType: 'image/png'));
          await tester.pumpAndSettle();
        }
        if (revoked) {
          expect(
            find.byType(PrivatePhotoJournalView, skipOffstage: false),
            findsNothing,
          );
          expect(saves, isEmpty);
        } else {
          expect(find.text('Owner A'), findsOneWidget);
          expect(find.byType(PrivatePhotoPixels), findsOneWidget);
          expect(saves, isEmpty);
          await tester.ensureVisible(find.text('Upload photo'));
          await tester.tap(find.text('Upload photo'));
          await tester.pumpAndSettle();
          expect(saves, hasLength(1));
          expect(
            base64Decode(saves.single.toRequest()['bytes'] as String),
            png,
          );
        }
      },
    );
  }
  for (final revoked in [false, true]) {
    testWidgets(
      'a chosen photo and caption require reauthorization on app switch (revoked: $revoked)',
      (tester) async {
        final pending = Completer<http.Response>();
        final session = SessionService(
          api: SessionApi(
            client: MockClient((request) async {
              if (request.url.path.endsWith('/telegram-auth')) {
                return accepted();
              }
              return pending.future;
            }),
          ),
        );
        addTearDown(session.dispose);
        final saves = <GardenPhotoUpload>[];
        await tester.pumpWidget(
          app(
            AuthenticationGate(
              session: session,
              telegram: FakeTelegram('synthetic launch'),
              onOpenTelegram: () {},
              onBrowseLibrary: () {},
              authenticatedBuilder: (_, _, _) => PrivatePhotoJournalView(
                entryId: entry,
                name: 'Owner A',
                load: (_) async => GardenPhotoPage([], null),
                image: (_) async => throw StateError('No saved photo'),
                pick: () async => (bytes: png, mimeType: 'image/png'),
                upload: (operation) async => saves.add(operation),
                remove: (_, _) async {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Add photo'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Choose a garden photo').last);
        await tester.pumpAndSettle();
        await tester.enterText(
          find.widgetWithText(TextField, 'Caption (optional)'),
          'New leaf',
        );
        await tester.pumpAndSettle();
        for (final state in [
          AppLifecycleState.inactive,
          AppLifecycleState.hidden,
          AppLifecycleState.inactive,
          AppLifecycleState.resumed,
        ]) {
          tester.binding.handleAppLifecycleStateChanged(state);
          await tester.pump();
          expect(find.text('New leaf'), findsNothing);
          expect(find.byType(PrivatePhotoPixels), findsNothing);
        }
        pending.complete(
          revoked
              ? http.Response('{"error":"invalid_session"}', 401)
              : http.Response(
                  jsonEncode({
                    'user_id': '12345678-1234-1234-1234-123456789abc',
                    'expires_at': DateTime.now()
                        .toUtc()
                        .add(const Duration(hours: 1))
                        .toIso8601String(),
                  }),
                  200,
                ),
        );
        await tester.pumpAndSettle();
        expect(saves, isEmpty);
        if (revoked) {
          expect(
            find.byType(PrivatePhotoUploadEditor, skipOffstage: false),
            findsNothing,
          );
          expect(
            find.byType(PrivatePhotoPixels, skipOffstage: false),
            findsNothing,
          );
          expect(find.text('New leaf', skipOffstage: false), findsNothing);
        } else {
          expect(find.text('New leaf'), findsOneWidget);
          expect(find.byType(PrivatePhotoPixels), findsOneWidget);
          await tester.ensureVisible(find.text('Upload photo'));
          await tester.tap(find.text('Upload photo'));
          await tester.pumpAndSettle();
          expect(saves.single.toRequest()['caption'], 'New leaf');
        }
        await tester.pumpWidget(const SizedBox());
      },
    );
  }

  testWidgets(
    'a saved photo reopens from the server and stays gone if deleted elsewhere',
    (tester) async {
      final photo = GardenPhoto.fromJson(photoJson(caption: 'Private photo'));
      var deleted = false;
      var reads = 0;
      await tester.pumpWidget(
        app(
          PrivatePhotoJournalView(
            entryId: entry,
            name: 'Owner A',
            load: (_) async => GardenPhotoPage(deleted ? [] : [photo], null),
            image: (id) async {
              reads++;
              if (deleted) {
                throw const SessionException('not_found', statusCode: 404);
              }
              return (photo: photo, bytes: png);
            },
            pick: () async => null,
            upload: (_) async {},
            remove: (_, _) async {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Open photo'));
      await tester.tap(find.text('Open photo'));
      await tester.pumpAndSettle();
      expect(find.text('Delete photo?'), findsOneWidget);
      Future<void> switchApps() async {
        final previousReads = reads;
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        await tester.pump();
        expect(find.text('Private photo'), findsNothing);
        expect(find.byType(PrivatePhotoPixels), findsNothing);
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pumpAndSettle();
        expect(reads, previousReads + 1);
      }

      await switchApps();
      expect(find.text('Delete photo?'), findsOneWidget);
      expect(find.byType(PrivatePhotoPixels), findsOneWidget);
      deleted = true;
      await switchApps();
      expect(find.byType(PrivatePhotoPixels), findsNothing);
      expect(find.text('Private photo'), findsNothing);
      expect(find.text('No photos yet'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'cancel, invalid replacement and reselect never upload stale bytes',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 500));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final valid = (bytes: png, mimeType: 'image/png');
      final picks = <PickedGardenPhoto?>[
        null,
        valid,
        (bytes: Uint8List(2), mimeType: 'image/png'),
        valid,
      ];
      var uploads = 0;
      await tester.pumpWidget(
        app(
          PrivatePhotoUploadEditor(
            entryId: entry,
            name: 'Test entry',
            pick: () async => picks.removeAt(0),
            save: (_) async => uploads++,
            onSaved: () {},
            onBack: () {},
            onAccessError: () => fail('Unexpected access error'),
          ),
        ),
      );
      final choose = find.widgetWithText(
        OutlinedButton,
        'Choose a garden photo',
      );
      final upload = find.widgetWithText(OutlinedButton, 'Upload photo');
      for (final enabled in [false, true, false, true]) {
        await tester.ensureVisible(choose);
        await tester.tap(choose);
        await tester.pumpAndSettle();
        expect(
          tester.widget<OutlinedButton>(upload).onPressed != null,
          enabled,
        );
        expect(
          find.byType(PrivatePhotoPixels),
          enabled ? findsOneWidget : findsNothing,
        );
        expect(
          find.textContaining('could not be opened'),
          picks.length == 1 ? findsOneWidget : findsNothing,
        );
        if (enabled || picks.length == 1) {
          final result = enabled
              ? find.byType(PrivatePhotoPixels)
              : find.textContaining('could not be opened');
          final bounds = tester.getRect(result);
          expect(bounds.top, greaterThanOrEqualTo(0));
          expect(bounds.bottom, lessThan(tester.getRect(upload).top));
        }
        expect(uploads, 0);
      }
      await tester.tap(upload);
      await tester.pumpAndSettle();
      expect(uploads, 1);
    },
  );
  test('image validation bounds dimensions and size; upload freezes bytes, caption and retry ID', () {
    validateGardenPhotoBytes(png, 'image/png');
    final edited = Uint8List.fromList(png);
    ByteData.sublistView(edited).setUint32(16, 9000);
    expect(
      () => validateGardenPhotoBytes(edited, 'image/png'),
      throwsFormatException,
    );
    expect(
      () => validateGardenPhotoBytes(png, 'image/svg+xml'),
      throwsFormatException,
    );
    final bytes = Uint8List.fromList(png),
        upload = GardenPhotoUpload(
          entryId: entry,
          bytes: bytes,
          mimeType: 'image/png',
          caption: 'Private',
        );
    final request = upload.toRequest();
    bytes[0] = 0;
    expect(upload.toRequest(), request);
    expect(base64Decode(request['bytes'] as String), png);
  });
  test('photo API uses opaque authorization, refuses redirects and supports bounded image responses over 1 MB', () async {
    final bytes = Uint8List(1024 * 1024 + 100)..setAll(0, png),
        calls = <Map<String, dynamic>>[];
    final api = SessionApi(
      client: MockClient((request) async {
        expect(request.headers['authorization'], 'Bearer opaque');
        expect(request.followRedirects, isFalse);
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        calls.add(body);
        final response = switch (body['action']) {
          'list' => {
            'photos': [photoJson()],
            'next_offset': null,
          },
          'get' => {'photo': photoJson(), 'bytes': base64Encode(bytes)},
          'upload' => {'photo': photoJson(caption: 'Private')},
          _ => {'success': true, 'photo_id': photoId},
        };
        return http.Response(jsonEncode(response), 200);
      }),
    );
    addTearDown(api.close);
    expect(
      (await api.listGardenPhotos('opaque', entry)).photos.single.id,
      photoId,
    );
    expect((await api.getGardenPhoto('opaque', entry, photoId)).bytes, bytes);
    final upload = GardenPhotoUpload(
      entryId: entry,
      bytes: png,
      mimeType: 'image/png',
      caption: 'Private',
    );
    await api.uploadGardenPhoto('opaque', upload);
    await api.uploadGardenPhoto('opaque', upload);
    expect(calls[2], calls[3]);
    await api.deleteGardenPhoto('opaque', entry, photoId, upload.id);
  });
  test('photo API treats non-JSON 401 as expired and never turns failed reads into empty journals', () async {
    var status = 401;
    final api = SessionApi(
      client: MockClient(
        (_) async => http.Response(
          status == 401 ? 'Proxy rejection' : '{"error":"photo_unavailable"}',
          status,
        ),
      ),
    );
    addTearDown(api.close);
    await expectLater(
      api.listGardenPhotos('opaque', entry),
      throwsA(
        isA<SessionException>().having((e) => e.statusCode, 'status', 401),
      ),
    );
    status = 503;
    await expectLater(
      api.listGardenPhotos('opaque', entry),
      throwsA(isA<SessionException>()),
    );
  });
  testWidgets(
    'private upload waits for Save, safely retries frozen bytes, and hides the entire draft when inactive',
    (tester) async {
      final saves = <GardenPhotoUpload>[];
      await tester.pumpWidget(
        app(
          PrivatePhotoJournalView(
            entryId: entry,
            name: 'Owner A',
            load: (_) async => GardenPhotoPage([], null),
            image: (_) async => throw StateError('No saved photo'),
            upload: (upload) async {
              saves.add(upload);
              throw const SessionException('network_timeout');
            },
            remove: (_, _) async {},
            pick: () async => (bytes: png, mimeType: 'image/png'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(OutlinedButton, 'Add photo'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.widgetWithText(OutlinedButton, 'Choose a garden photo'),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, 'Caption (optional)'),
        'Private draft A',
      );
      expect(saves, isEmpty);
      await tester.tap(find.widgetWithText(OutlinedButton, 'Upload photo'));
      await tester.pumpAndSettle();
      expect(saves, hasLength(1));
      await tester.tap(find.widgetWithText(OutlinedButton, 'Retry'));
      await tester.pumpAndSettle();
      expect(identical(saves[0], saves[1]), isTrue);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      expect(find.text('Private draft A'), findsNothing);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.text('No photos yet'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'delete needs explicit confirmation; an expired write removes private captions and pixels',
    (tester) async {
      final photo = GardenPhoto.fromJson(photoJson(caption: 'Private saved A'));
      var deletes = 0;
      await tester.pumpWidget(
        app(
          PrivatePhotoJournalView(
            entryId: entry,
            name: 'Owner A',
            load: (_) async => GardenPhotoPage([photo], null),
            image: (_) async => (photo: photo, bytes: png),
            upload: (_) async {},
            pick: () async => null,
            remove: (_, _) async {
              deletes++;
              throw const SessionException('invalid_session', statusCode: 401);
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Open photo'));
      await tester.tap(find.text('Open photo'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.widgetWithText(OutlinedButton, 'Delete photo?'),
      );
      await tester.tap(find.widgetWithText(OutlinedButton, 'Delete photo?'));
      await tester.pumpAndSettle();
      expect(deletes, 0);
      await tester.scrollUntilVisible(
        find.text('Confirm delete'),
        150,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.text('Confirm delete'));
      await tester.pumpAndSettle();
      expect(deletes, 1);
      expect(find.text('Private saved A'), findsNothing);
      expect(find.byType(PrivatePhotoPixels), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
