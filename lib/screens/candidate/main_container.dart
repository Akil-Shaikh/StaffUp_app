import 'package:flutter/material.dart';
import 'discover_screen.dart';
import 'status_screen.dart';
import 'profile_screen.dart';

class CandidateMainContainer extends StatefulWidget {
  final int initialIndex;
  const CandidateMainContainer({super.key, this.initialIndex = 0});

  @override
  State<CandidateMainContainer> createState() => _CandidateMainContainerState();
}

class _CandidateMainContainerState extends State<CandidateMainContainer> {
  late int _currentIndex;

  final List<Widget> _screens = [
    const CandidateDiscoverScreen(),
    const CandidateStatusScreen(),
    const CandidateProfileScreen(),
  ];

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _screens,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.explore_outlined),
            selectedIcon: Icon(Icons.explore),
            label: 'Explore',
          ),
          NavigationDestination(
            icon: Icon(Icons.assignment_outlined),
            selectedIcon: Icon(Icons.assignment),
            label: 'Applications',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
