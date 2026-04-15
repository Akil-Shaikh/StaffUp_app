import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'services/theme_provider.dart';

import 'screens/auth/login_screen.dart';
import 'screens/auth/register_screen.dart';
import 'screens/recruiter/dashboard_screen.dart';
import 'screens/recruiter/create_job_screen.dart';
import 'screens/recruiter/profile_screen.dart';
import 'screens/admin/dashboard_screen.dart';
import 'screens/admin/users_screen.dart';
import 'screens/admin/jobs_screen.dart';
import 'screens/shared/settings_screen.dart';
import 'screens/shared/notifications_screen.dart';
import 'screens/candidate/main_container.dart';
import 'screens/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const StaffUpApp());
}

class StaffUpApp extends StatefulWidget {
  const StaffUpApp({super.key});
  @override
  State<StaffUpApp> createState() => _StaffUpAppState();
}

class _StaffUpAppState extends State<StaffUpApp> {
  final _themeProvider = ThemeProvider();

  @override
  void initState() {
    super.initState();
    _themeProvider.addListener(() => setState(() {}));
  }

  @override
  Widget build(BuildContext context) {
    const seed = Color(0xFF4F46E5); // Indigo 600
    const blue = Color(0xFF2563EB); // Blue 600
    const slate = Color(0xFF0F172A); // Slate 900

    // ── Navigation Bar Theme ────────────────────────────────────────
    final navThemeDark = NavigationBarThemeData(
      backgroundColor: const Color(0xFF0F172A), // Slate 900
      indicatorColor: seed.withValues(alpha: 0.2),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return GoogleFonts.plusJakartaSans(color: seed, fontSize: 12, fontWeight: FontWeight.w800);
        }
        return GoogleFonts.plusJakartaSans(color: Colors.grey[400], fontSize: 12, fontWeight: FontWeight.w600);
      }),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return const IconThemeData(color: seed, size: 26);
        return IconThemeData(color: Colors.grey[400], size: 24);
      }),
    );

    final navThemeLight = NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: seed.withValues(alpha: 0.1),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return GoogleFonts.plusJakartaSans(color: seed, fontSize: 12, fontWeight: FontWeight.w800);
        }
        return GoogleFonts.plusJakartaSans(color: Colors.grey[600], fontSize: 12, fontWeight: FontWeight.w600);
      }),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return const IconThemeData(color: seed, size: 26);
        return IconThemeData(color: Colors.grey[600], size: 24);
      }),
    );

    // ── Shared Component Themes ──────────────────────────────────────
    final buttonTheme = ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        elevation: 0,
        backgroundColor: seed,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 18),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.w800, letterSpacing: -0.5),
      ),
    );

    final inputThemeLight = InputDecorationTheme(
      filled: true,
      fillColor: const Color(0xFFF8FAFC), // Slate 50
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: Colors.blueGrey.shade200)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: Colors.blueGrey.shade200)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: seed, width: 2)),
      labelStyle: TextStyle(color: Colors.blueGrey.shade500, fontWeight: FontWeight.w600),
      hintStyle: TextStyle(color: Colors.blueGrey.shade400, fontWeight: FontWeight.w500),
    );

    final inputThemeDark = InputDecorationTheme(
      filled: true,
      fillColor: const Color(0xFF1E293B), // Slate 800
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFF334155))),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFF334155))),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: seed, width: 2)),
      labelStyle: const TextStyle(color: Colors.grey, fontWeight: FontWeight.w600),
    );

    // ── Light theme ─────────────────────────────────────────────────
    final lightTheme = ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: seed,
        primary: seed,
        secondary: blue,
        tertiary: slate,
        error: const Color(0xFFE11D48), // Rose 600
        brightness: Brightness.light,
      ),
      scaffoldBackgroundColor: const Color(0xFFFBFDFF),
      cardColor: Colors.white,
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 10,
        shadowColor: seed.withValues(alpha: 0.05),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: Color(0xFFF1F5F9)),
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.white.withValues(alpha: 0.8),
        foregroundColor: slate,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: GoogleFonts.plusJakartaSans(
          color: slate,
          fontSize: 20,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.5,
        ),
      ),
      elevatedButtonTheme: buttonTheme,
      inputDecorationTheme: inputThemeLight,
      navigationBarTheme: navThemeLight,
      textTheme: GoogleFonts.plusJakartaSansTextTheme(ThemeData.light().textTheme),
      useMaterial3: true,
    );

    // ── Dark theme ──────────────────────────────────────────────────
    final darkTheme = ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: seed,
        primary: seed,
        secondary: blue,
        tertiary: Colors.white,
        brightness: Brightness.dark,
        surface: const Color(0xFF0F172A),
      ),
      scaffoldBackgroundColor: const Color(0xFF020617),
      cardColor: const Color(0xFF1E293B),
      cardTheme: CardThemeData(
        color: const Color(0xFF1E293B),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: Color(0xFF334155)),
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: const Color(0xFF0F172A).withValues(alpha: 0.8),
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: GoogleFonts.plusJakartaSans(
          color: Colors.white,
          fontSize: 20,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.5,
        ),
      ),
      elevatedButtonTheme: buttonTheme,
      inputDecorationTheme: inputThemeDark,
      navigationBarTheme: navThemeDark,
      textTheme: GoogleFonts.plusJakartaSansTextTheme(ThemeData.dark().textTheme),
      useMaterial3: true,
    );

    return MaterialApp(
      title: 'StaffUp',
      debugShowCheckedModeBanner: false,
      themeMode: _themeProvider.mode,
      theme: lightTheme,
      darkTheme: darkTheme,
      initialRoute: '/',
      routes: {
        '/': (context) => const SplashScreen(),
        '/login': (context) => const LoginScreen(),
        '/register': (context) => const RegisterScreen(),
        '/candidate/discover': (context) => const CandidateMainContainer(initialIndex: 0),
        '/candidate/status': (context) => const CandidateMainContainer(initialIndex: 1),
        '/candidate/profile': (context) => const CandidateMainContainer(initialIndex: 2),
        '/recruiter/dashboard': (context) => const RecruiterDashboardScreen(),
        '/recruiter/job/create': (context) => const RecruiterCreateJobScreen(),
        '/recruiter/profile': (context) => const RecruiterProfileScreen(),
        '/settings': (context) => SettingsScreen(themeProvider: _themeProvider),
        '/notifications': (context) => const NotificationsScreen(),
        '/admin/dashboard': (context) => const AdminDashboardScreen(),
        '/admin/users': (context) => const AdminUsersScreen(),
        '/admin/jobs': (context) => const AdminJobsScreen(),
      },
    );
  }
}
