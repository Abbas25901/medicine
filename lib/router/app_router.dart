import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

// pages
import '../pages/home_page.dart';
import '../pages/login_page.dart';
import '../pages/dashboard_page.dart';
import '../pages/add_medication_page.dart';
import '../pages/medication_schedule__page.dart';
import '../pages/medications_screen.dart';
import '../pages/intake_logs_page.dart';
import '../pages/sigup_page.dart';
import '../pages/profile_page.dart';


class MainScreen extends StatelessWidget {
  final Widget child;

  const MainScreen({super.key, required this.child});

  int _getIndex(BuildContext context) {
    final location = GoRouterState.of(context).uri.toString();

    if (location.startsWith('/dashboard')) return 0;
    if (location.startsWith('/medications')) return 1;
    if (location.startsWith('/schedule')) return 2;
    if (location.startsWith('/profile')) return 3; // 🔥 بدل history

    return 0;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: child,

      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 10,
            ),
          ],
        ),
        child: BottomNavigationBar(
          backgroundColor: Colors.white,
          type: BottomNavigationBarType.fixed,
          elevation: 10,

          currentIndex: _getIndex(context),

          selectedItemColor: Colors.teal,
          unselectedItemColor: Colors.grey,

          onTap: (index) {
            switch (index) {
              case 0:
                context.go('/dashboard');
                break;
              case 1:
                context.go('/medications');
                break;
              case 2:
                context.go('/schedule');
                break;
              case 3:
                context.go('/profile'); // 🔥 بدل history
                break;
            }
          },

          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home),
              label: "Home",
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.medication),
              label: "Meds",
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.calendar_today),
              label: "Schedule",
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person), // 🔥 بدل icon
              label: "Profile", // 🔥 بدل النص
            ),
          ],
        ),
      ),
    );
  }
}

final GoRouter appRouter = GoRouter(
  initialLocation: '/home',

  routes: [


    GoRoute(
      path: '/home',
      builder: (context, state) => const HomePage(),
    ),

    GoRoute(
      path: '/login',
      builder: (context, state) => const Login(),
    ),

    GoRoute(
      path: '/signup',
      builder: (context, state) => const SignUpPage(),
    ),


    ShellRoute(
      builder: (context, state, child) {
        return MainScreen(child: child);
      },
      routes: [

        GoRoute(
          path: '/dashboard',
          builder: (context, state) => const DashboardPage(),
        ),

        GoRoute(
          path: '/add',
          builder: (context, state) => const AddTreatmentScreen(),
        ),

        GoRoute(
          path: '/schedule',
          builder: (context, state) => const MedicationSchedulePage(),
        ),

        GoRoute(
          path: '/medications',
          builder: (context, state) => const MedicationScreen(),
        ),

        GoRoute(
          path: '/intake-logs',
          builder: (context, state) => const IntakeLogsPage(),
        ),

        GoRoute(
          path: '/profile',
          builder: (context, state) => const ProfilePage(),
        ),
      ],
    ),
  ],
);
