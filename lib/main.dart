import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'data/database/app_database.dart';
import 'services/notification_service.dart';
import 'services/receipt_storage.dart';
import 'state/app_state.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final appState = AppState(
    database: AppDatabase(),
    notifications: NotificationService(),
    receipts: ReceiptStorage(),
  );
  runApp(WarrantyWalletApp(appState: appState));
}
