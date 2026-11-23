import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:user_app/app/user_app.dart';
import 'package:user_app/features/auth/shared/auth_providers.dart';
import 'package:user_app/features/preview/preview_app.dart';

// Change here to use local machine server
const String _env = String.fromEnvironment('ENV', defaultValue: 'local');
// const String _env = 'dev';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (const bool.fromEnvironment('TEST_MODE')) {
    runApp(const PreviewApp());
    return;
  }
  try {
    await dotenv.load(fileName: '.env.$_env');
  } catch (error) {
    debugPrint('NextLead startup configuration failed: ${error.runtimeType}');
    runApp(
      const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          body: Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'NextLead could not load its configuration. Please reinstall or update the app.',
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      ),
    );
    return;
  }
  runApp(
    ProviderScope(
      overrides: [
        firebasePhoneLoginProvider.overrideWithValue(
          !kIsWeb &&
              defaultTargetPlatform == TargetPlatform.android &&
              const bool.fromEnvironment(
                'FIREBASE_PHONE_LOGIN',
                defaultValue: true,
              ),
        ),
      ],
      child: const UserApp(),
    ),
  );
}
