import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:turfio/firebase_options.dart';
import 'package:turfio/router/app_router.dart';
import 'package:turfio/theme/app_theme.dart';
import 'package:turfio/auth_service.dart';
import 'package:turfio/login_screen.dart';
import 'package:turfio/owner_home.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(
    const ProviderScope(
      child: TurfFlowApp(),
    ),
  );
}

class TurfFlowApp extends StatelessWidget {
  const TurfFlowApp({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: AuthService().authStateChanges,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return MaterialApp(
            theme: AppTheme.lightTheme,
            debugShowCheckedModeBanner: false,
            home: const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            ),
          );
        }

        if (snapshot.hasData && snapshot.data != null) {
          return RoleGatekeeper(user: snapshot.data!);
        }

        // User is logged out, show the auth gate
        return MaterialApp(
          title: 'TurfFlow',
          theme: AppTheme.lightTheme,
          home: const LoginScreen(),
          debugShowCheckedModeBanner: false,
        );
      },
    );
  }
}

class RoleGatekeeper extends StatefulWidget {
  final User user;
  const RoleGatekeeper({super.key, required this.user});

  @override
  State<RoleGatekeeper> createState() => _RoleGatekeeperState();
}

class _RoleGatekeeperState extends State<RoleGatekeeper> {
  String? _role;

  @override
  void initState() {
    super.initState();
    _fetchRole();
  }

  Future<void> _fetchRole() async {
    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(widget.user.uid).get();
      if (mounted) {
        setState(() {
          _role = doc.data()?['role'] as String? ?? 'player';
        });
      }
    } catch (_) {
      if (mounted) setState(() => _role = 'player');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_role == null) {
      // Soft UI loading shimmer
      return MaterialApp(
        theme: AppTheme.lightTheme,
        debugShowCheckedModeBanner: false,
        home: const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    if (_role == 'owner') {
      return MaterialApp(
        title: 'TurfFlow Owner',
        theme: AppTheme.lightTheme,
        debugShowCheckedModeBanner: false,
        home: const OwnerHomeScreen(),
      );
    }

    return MaterialApp.router(
      title: 'TurfFlow Player',
      theme: AppTheme.lightTheme,
      routerConfig: goRouter,
      debugShowCheckedModeBanner: false,
    );
  }
}
