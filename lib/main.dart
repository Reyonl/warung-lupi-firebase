import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/navigation.dart';
import 'core/theme/app_theme.dart';
import 'firebase_options.dart';
import 'providers/providers.dart';
import 'repositories/repository_factory.dart';
import 'screens/home_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Inisialisasi Firebase, Offline Persistence, & Anonymous Auth
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    FirebaseFirestore.instance.settings = const Settings(
      persistenceEnabled: true,
      cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
    );
    await _ensureAnonymousAuth();
  } catch (_) {}

  runApp(const RekapanWarungApp());
}

/// Pastikan sesi anonymous terautentikasi sebelum layar memuat data.
///
/// Security rules Firestore menolak semua read/write bila `request.auth == null`
/// — sign-in anonymous yang timeout (jaringan lambat saat pertama buka) bikin
/// aplikasi tampak "tidak terkoneksi database" dan kosong. Dipanggil berulang
/// (retry) dengan timeout yang realistis; bila tetap gagal (benar-benar
/// offline), aplikasi tetap terbuka dan data mengalir dari cache lokal.
Future<void> _ensureAnonymousAuth() async {
  for (var attempt = 0; attempt < 3; attempt++) {
    if (FirebaseAuth.instance.currentUser != null) return;
    try {
      await FirebaseAuth.instance
          .signInAnonymously()
          .timeout(const Duration(seconds: 10));
      return;
    } catch (_) {
      // Jeda lalu coba lagi — sign-in pertama kali bisa lambat (network).
      if (attempt < 2) {
        await Future.delayed(Duration(seconds: 2 * (attempt + 1)));
      }
    }
  }
}

class RekapanWarungApp extends StatelessWidget {
  const RekapanWarungApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) =>
              DashboardProvider(RepositoryFactory.dashboardRepository()),
        ),
        ChangeNotifierProvider(
          create: (_) =>
              CustomerProvider(RepositoryFactory.customerRepository()),
        ),
        ChangeNotifierProvider(
          create: (_) =>
              CategoryProvider(RepositoryFactory.categoryRepository()),
        ),
        ChangeNotifierProvider(
          create: (_) => ProductProvider(RepositoryFactory.productRepository()),
        ),
        ChangeNotifierProvider(
          create: (_) => TransactionListProvider(
            RepositoryFactory.transactionRepository(),
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => CigaretteReportProvider(
            RepositoryFactory.cigaretteReportRepository(),
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => ExpenseProvider(RepositoryFactory.expenseRepository()),
        ),
        ChangeNotifierProvider(
          create: (_) =>
              BonDraftProvider(RepositoryFactory.transactionRepository()),
        ),
      ],
      child: MaterialApp(
        navigatorKey: Nav.navigatorKey,
        title: 'Warung Lupi',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        themeMode: ThemeMode.light,
        home: const HomeShell(),
      ),
    );
  }
}
