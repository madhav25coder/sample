import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:warranty_wallet/app.dart';
import 'package:warranty_wallet/data/database/app_database.dart';
import 'package:warranty_wallet/services/notification_service.dart';
import 'package:warranty_wallet/services/receipt_storage.dart';
import 'package:warranty_wallet/state/app_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  testWidgets('splash reaches the login screen and validates an empty sign in', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final database = AppDatabase(
      databaseFactoryOverride: databaseFactoryFfi,
      pathOverride: inMemoryDatabasePath,
    );
    addTearDown(database.close);
    final appState = AppState(
      database: database,
      notifications: NotificationService(),
      receipts: ReceiptStorage(),
    );

    // Real async startup (SQLite + preferences) runs before the widget tree so
    // the splash screen's second `initialize()` call returns immediately.
    await tester.runAsync(() async {
      await appState.initialize();
    });
    expect(appState.initialized, isTrue);
    expect(appState.startupError, isNull);

    await tester.pumpWidget(WarrantyWalletApp(appState: appState));
    expect(find.text('Every warranty. One wallet.'), findsOneWidget);

    // Advance past the splash delay (1.5 s) and the page transition (420 ms).
    await tester.pump(const Duration(milliseconds: 1600));
    await tester.pump(const Duration(milliseconds: 450));
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Sign In'), findsOneWidget);

    await tester.tap(find.text('Sign In'));
    await tester.pump();

    expect(find.text('Email is required'), findsOneWidget);
    expect(find.text('Password is required'), findsOneWidget);
  });
}
