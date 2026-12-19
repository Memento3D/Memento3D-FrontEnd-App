import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;

import 'package:shared_preferences/shared_preferences.dart';
import 'package:memento3d_frontend_app/core/network/api_client.dart';
import 'package:memento3d_frontend_app/features/home/presentation/screens/main_screen.dart';
import 'package:memento3d_frontend_app/features/scans/data/repositories/scan_repository.dart';
import 'package:memento3d_frontend_app/features/scans/data/services/scan_service.dart';
import 'package:memento3d_frontend_app/features/customization/presentation/create_model_screen.dart';
import 'package:memento3d_frontend_app/features/scans/presentation/widgets/create_scan_dialog.dart';
import 'package:memento3d_frontend_app/features/scans/presentation/widgets/scan_details_sheet.dart';
import 'package:memento3d_frontend_app/l10n/app_localizations.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _Client client;
  late Completer<http.Response> creation;
  var posts = 0;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    posts = 0;
    client = _Client((request) async {
      if (request.method == 'POST') {
        expect(request.url.path, '/api/v1/scans');
        posts++;
        return creation.future;
      }
      return http.Response('{"scans":[]}', 200);
    });
    ScanRepository.instance.clear();
    ScanRepository.instance.setService(
      ScanService(apiClient: ApiClient(client: client)),
    );
    // Serve bundled font bytes under the variants GoogleFonts requests. No network.
    GoogleFonts.config.allowRuntimeFetching = false;
    final bytes = ByteData.sublistView(
      File('assets/fonts/PlusJakartaSans.ttf').readAsBytesSync(),
    );
    final variants = [
      'Regular',
      'Medium',
      'SemiBold',
      'Bold',
      'ExtraBold',
      'Light',
      'ExtraLight',
    ];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler('flutter/assets', (message) async {
          final key = utf8.decode(
            message!.buffer.asUint8List(
              message.offsetInBytes,
              message.lengthInBytes,
            ),
          );
          if (key == 'AssetManifest.bin') {
            return const StandardMessageCodec().encodeMessage({
              for (final v in variants)
                'assets/fonts/PlusJakartaSans-$v.ttf': [
                  {'asset': 'assets/fonts/PlusJakartaSans-$v.ttf'},
                ],
            });
          }
          if (key.startsWith('assets/fonts/PlusJakartaSans-')) return bytes;
          final file = File(key);
          return file.existsSync()
              ? ByteData.sublistView(file.readAsBytesSync())
              : null;
        });
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/camera'),
          (call) async =>
              call.method == 'availableCameras' ? <dynamic>[] : null,
        );
  });
  tearDown(() {
    client.close();
    ScanRepository.instance.clear();
    ScanRepository.instance.setService(ScanService());
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler('flutter/assets', null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/camera'),
          null,
        );
  });

  Future<void> launch(WidgetTester tester, bool main) async {
    creation = Completer<http.Response>();
    final report = FlutterError.onError;
    // Existing offstage HomeTab tiles emit a decoration diagnostic unrelated
    // to navigation. Keep every other framework error visible to these tests.
    FlutterError.onError = (details) {
      if (details.exceptionAsString().contains(
        'ListTile background color or ink splashes may be invisible.',
      )) {
        return;
      }
      report?.call(details);
    };
    addTearDown(() => FlutterError.onError = report);

    tester.view.physicalSize = const Size(800, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        navigatorObservers: [_HandoffObserver()],
        locale: const Locale('vi'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: const MainScreen(),
      ),
    );
    await tester.runAsync(GoogleFonts.pendingFonts);
    await tester.pumpAndSettle();
    if (main) {
      await tester.tap(
        find
            .ancestor(
              of: find.byIcon(Icons.add_rounded).last,
              matching: find.byType(GestureDetector),
            )
            .first,
      );
    }
    // CreateModelScreen shows an indeterminate progress bar while it loads,
    // so pump a fixed time instead of waiting for animations to settle.
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets('recent scan opens its details and view all stays in studio', (
    tester,
  ) async {
    client = _Client(
      (request) async => http.Response(
        jsonEncode({
          'scans': [
            for (var i = 0; i < 7; i++)
              {
                'id': 'scan-$i',
                'name': 'Scan $i',
                'input_mode': 'image',
                'status': 'done',
                'file_count': 1,
                'total_size_bytes': 1,
                'created_at': '2026-10-13T00:00:00Z',
              },
          ],
        }),
        200,
      ),
    );
    ScanRepository.instance.setService(
      ScanService(apiClient: ApiClient(client: client)),
    );
    tester.view.physicalSize = const Size(800, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(home: MainScreen()));
    await tester.runAsync(GoogleFonts.pendingFonts);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Scan 0'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<ScanDetailsSheet>(find.byType(ScanDetailsSheet)).scan.id,
      'scan-0',
    );
    Navigator.of(tester.element(find.byType(ScanDetailsSheet))).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Xem tất cả'));
    await tester.pumpAndSettle();
    expect(find.text('Thu gọn'), findsOneWidget);
    expect(find.text('Dashboard • Danh sách phiên Scan'), findsNothing);
    expect(find.text('Scan 6'), findsOneWidget);
  });

  testWidgets(
    'MainScreen create button opens the 3D model creator without creating a scan',
    (tester) async {
      await launch(tester, true);
      expect(find.byType(CreateModelScreen), findsOneWidget);
      expect(find.byType(CreateScanDialog), findsNothing);
      expect(posts, 0);

      Navigator.of(tester.element(find.byType(CreateModelScreen))).pop();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(CreateModelScreen), findsNothing);
      expect(find.byType(MainScreen), findsOneWidget);
      expect(posts, 0);

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    },
  );
}

class _HandoffObserver extends NavigatorObserver {
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is MaterialPageRoute && previousRoute != null) {
      expect(find.byType(CreateScanDialog, skipOffstage: false), findsNothing);
    }
    super.didPush(route, previousRoute);
  }
}

class _Client extends http.BaseClient {
  _Client(this.handler);
  final Future<http.Response> Function(http.BaseRequest) handler;
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final response = await handler(request);
    return http.StreamedResponse(
      Stream.value(response.bodyBytes),
      response.statusCode,
    );
  }
}
