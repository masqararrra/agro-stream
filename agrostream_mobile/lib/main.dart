import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:agrostream_mobile/features/auth/ui/login_screen.dart';
import 'package:agrostream_mobile/features/map/ui/map_screen.dart';
import 'package:agrostream_mobile/features/auth/providers/auth_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('ru_RU', null);
  runApp(const ProviderScope(child: AgroStreamApp()));
}

class AgroColors {
  static const primary = Color(0xFF00A36C);
  static const secondary = Color(0xFF1B1F24);
  static const accent = Color(0xFFFBBF24);
  static const background = Color(0xFFF8FAFC);
  static const danger = Color(0xFFEF4444);
}

class AgroTheme {
  static final cardShadow = [
    BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 24, offset: const Offset(0, 12))
  ];
  static const borderRadius = 24.0;
}

class AgroStreamApp extends ConsumerWidget {
  const AgroStreamApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    
    return MaterialApp(
      title: 'AgroStream Pro',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true, 
        fontFamily: 'Roboto',
        colorScheme: ColorScheme.fromSeed(seedColor: AgroColors.primary),
      ),
      home: auth.isAuthenticated ? const MapScreen() : const LoginScreen(),
    );
  }
}