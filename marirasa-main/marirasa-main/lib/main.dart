import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:ui_marirasa/data/auth_repository.dart';
import 'package:ui_marirasa/data/customer_repository.dart';
import 'package:ui_marirasa/data/driver_repository.dart';
import 'package:ui_marirasa/data/local_database.dart';
import 'package:ui_marirasa/data/seller_repository.dart';
import 'package:ui_marirasa/screens/auth/welcome_screen.dart';
import 'package:ui_marirasa/screens/customer/customer_main_screen.dart';
import 'package:ui_marirasa/screens/dashboard/main_screen.dart';
import 'package:ui_marirasa/screens/driver/driver_main_screen.dart';
import 'package:ui_marirasa/theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await LocalDatabase.instance.initialize();
  await AuthRepository().initialize();
  await CustomerRepository().initialize();
  await SellerRepository().initialize();
  await DriverRepository().initialize();
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );
  runApp(const MariRasaApp());
}

class MariRasaApp extends StatelessWidget {
  const MariRasaApp({super.key});

  @override
  Widget build(BuildContext context) {
    final currentUser = AuthRepository().currentUser;
    final Widget initialScreen = switch (currentUser?.role) {
      null => const WelcomeScreen(),
      'driver' => const DriverMainScreen(),
      'seller' => const MainScreen(),
      _ => const CustomerMainScreen(),
    };

    return MaterialApp(
      title: 'MariRasa',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.theme,
      home: initialScreen,
    );
  }
}
