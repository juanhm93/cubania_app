import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../auth/domain/student_profile.dart';
import '../../profile/presentation/profile_screen.dart';
import '../../review/presentation/review_screen.dart';

/// Home once signed in: the daily review and the profile, as tabs.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.student});

  final StudentProfile student;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Only the visible tab is built. Leaving the review disposes its state;
      // coming back asks the server, which resumes the session where it was.
      body: switch (_index) {
        0 => ReviewScreen(student: widget.student),
        _ => ProfileScreen(student: widget.student),
      },
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: CubaniaColors.line)),
        ),
        child: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: (index) => setState(() => _index = index),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.local_fire_department_outlined),
              selectedIcon: Icon(Icons.local_fire_department),
              label: 'Repaso',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person),
              label: 'Perfil',
            ),
          ],
        ),
      ),
    );
  }
}
