import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'app/theme.dart';
import 'app/router.dart';
import 'firebase_options.dart';
import 'services/audio_service.dart';
import 'services/purchase_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  await AudioService().initialize();
  await PurchaseService().initialize();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'LIAR — The Game of Bluff',
      theme: createAppTheme(),
      routerConfig: appRouter,
      debugShowCheckedModeBanner: false,
    );
  }
}
