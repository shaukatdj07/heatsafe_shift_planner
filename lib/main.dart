import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_core/firebase_core.dart';
import 'data/datasources/local/app_database.dart';
import 'core/widgets/startup_error_app.dart';
import 'core/services/injection.dart';
import 'package:flutter/widgets.dart';
import 'firebase_options.dart';
import 'app.dart';


Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await _start();
}

Future<void> _start() async {
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    final preferences = await SharedPreferences.getInstance();
    await configureDependencies(preferences);
    await sl<AppDatabase>().instance;
    runApp(const HeatSafeApp());
  } on Object {
    runApp(StartupErrorApp(onRetry: _start));
  }
}
