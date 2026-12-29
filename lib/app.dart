import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'core/constants/app_constants.dart';
import 'core/theme/app_theme.dart';
import 'screens/splash/splash_screen.dart';
import 'state/app_state.dart';

/// Root widget: provides [AppState] and the light Material 3 theme, starting
/// at the animated splash screen.
class WarrantyWalletApp extends StatelessWidget {
  const WarrantyWalletApp({super.key, required this.appState});

  final AppState appState;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<AppState>.value(
      value: appState,
      child: MaterialApp(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        themeMode: ThemeMode.light,
        home: const SplashScreen(),
        builder: (context, child) {
          final media = MediaQuery.of(context);
          final scaled = media.textScaler.clamp(
            minScaleFactor: 0.9,
            maxScaleFactor: 1.2,
          );
          return MediaQuery(
            data: media.copyWith(textScaler: scaled),
            child: child ?? const SizedBox.shrink(),
          );
        },
      ),
    );
  }
}
