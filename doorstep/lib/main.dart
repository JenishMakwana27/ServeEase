import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Firebase Core, catching exceptions gracefully for mock offline execution
  try {
    await Firebase.initializeApp();
    print('Firebase Core initialized successfully.');
  } catch (e) {
    print('------------------------------------------------------------');
    print('[FIREBASE WARNING] Firebase Core failed to initialize:');
    print(e.toString());
    print('Proceeding in MOCK/BYPASS authentication mode for testing.');
    print('------------------------------------------------------------');
  }

  runApp(
    const ProviderScope(
      child: DoorStepApp(),
    ),
  );
}

class DoorStepApp extends ConsumerWidget {
  const DoorStepApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      title: 'DoorStep',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      routerConfig: router,
    );
  }
}
