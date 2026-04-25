import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class MainScaffold extends StatelessWidget {
  final StatefulNavigationShell navigationShell;

  const MainScaffold({super.key, required this.navigationShell});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true, // This allows the body to scroll underneath the floating nav bar
      body: navigationShell,
      bottomNavigationBar: SafeArea(
        bottom: false,
        child: Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.only(topLeft: Radius.circular(30), topRight: Radius.circular(30)),
            boxShadow: [
              BoxShadow(
                color: Color(0x1A000000),
                blurRadius: 20,
                offset: Offset(0, -5),
              )
            ],
          ),
          child: ClipRRect(
            borderRadius: const BorderRadius.only(topLeft: Radius.circular(30), topRight: Radius.circular(30)),
            child: BottomNavigationBar(
              backgroundColor: Colors.white,
              elevation: 0,
              type: BottomNavigationBarType.fixed,
              currentIndex: navigationShell.currentIndex,
              showSelectedLabels: false,
              showUnselectedLabels: false,
              onTap: (index) => navigationShell.goBranch(
                index,
                initialLocation: index == navigationShell.currentIndex,
              ),
              items: [
                BottomNavigationBarItem(
                  icon: const Padding(padding: EdgeInsets.all(12.0), child: Icon(Icons.explore_outlined)),
                  activeIcon: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: const BoxDecoration(color: Color(0xFF2E7D32), shape: BoxShape.circle),
                    child: const Icon(Icons.explore, color: Colors.white),
                  ),
                  label: 'Discover',
                ),
                BottomNavigationBarItem(
                  icon: const Padding(padding: EdgeInsets.all(12.0), child: Icon(Icons.calendar_month_outlined)),
                  activeIcon: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: const BoxDecoration(color: Color(0xFF2E7D32), shape: BoxShape.circle),
                    child: const Icon(Icons.calendar_month, color: Colors.white),
                  ),
                  label: 'Bookings',
                ),
                BottomNavigationBarItem(
                  icon: const Padding(padding: EdgeInsets.all(12.0), child: Icon(Icons.person_outline)),
                  activeIcon: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: const BoxDecoration(color: Color(0xFF2E7D32), shape: BoxShape.circle),
                    child: const Icon(Icons.person, color: Colors.white),
                  ),
                  label: 'Profile',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
