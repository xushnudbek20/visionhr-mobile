import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hr_mobile/features/auth/presentation/login_provider.dart';
import 'package:hr_mobile/features/dashboard/presentation/dashboard_screen.dart';
import 'package:hr_mobile/features/manage/manage_screen.dart';
import 'package:hr_mobile/shared/theme/desk.dart';

/// Oddiy xodim — faqat o'z davomati. Direktor / HR (`can_manage_staff`)
/// pastki menyu orqali "Boshqaruv" va "Mening ishim" o'rtasida almashadi.
class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final canManage =
        ref.watch(authProvider.select((s) => s.user?.canManageStaff ?? false));
    if (!canManage) return const DashboardScreen();

    return Scaffold(
      body: IndexedStack(index: _tab, children: const [
        ManageScreen(),
        DashboardScreen(),
      ]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        backgroundColor: Colors.white,
        indicatorColor: Desk.mint,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.groups_outlined),
              selectedIcon: Icon(Icons.groups),
              label: 'Boshqaruv'),
          NavigationDestination(
              icon: Icon(Icons.badge_outlined),
              selectedIcon: Icon(Icons.badge),
              label: 'Mening ishim'),
        ],
      ),
    );
  }
}
