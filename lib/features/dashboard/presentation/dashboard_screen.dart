import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:hr_mobile/features/dashboard/presentation/dashboard_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:hr_mobile/features/auth/presentation/login_provider.dart';
import 'package:hr_mobile/features/dashboard/presentation/widgets/user_card.dart';
import 'package:hr_mobile/features/dashboard/presentation/widgets/action_card.dart';
import 'package:hr_mobile/features/dashboard/presentation/monthly_report_screen.dart';
import 'package:hr_mobile/features/day_off/day_off_screen.dart';
import 'package:hr_mobile/features/finance/my_salary.dart';
import 'package:hr_mobile/features/dashboard/presentation/widgets/inout_list.dart';
import 'package:hr_mobile/features/dashboard/presentation/liveness/liveness_screen.dart';
import 'package:hr_mobile/core/utils/haversine_util.dart';
import 'package:hr_mobile/core/utils/permission_helper.dart';
import 'package:hr_mobile/core/utils/location_util.dart';
import 'package:hr_mobile/shared/widgets/permission_guide_dialog.dart';
import 'package:hr_mobile/core/constants/app_colors.dart';
import 'package:hr_mobile/shared/theme/desk.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  bool _isActionLoading = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(dashboardProvider.notifier).refresh());
  }

  void _handleWorkAction() async {
    if (_isActionLoading) return;
    setState(() => _isActionLoading = true);
    try {
      final state = ref.read(dashboardProvider);
      final user = ref.read(authProvider).user;
      if (user == null || state.userDetails == null) {
        _showMessage('Filial ma’lumotlari yuklanmagan. Sahifani yangilang');
        return;
      }

      final status = await PermissionHelper.requestLocationPermission();
      if (!mounted) return;
      if (!status.isGranted) {
        await showPermissionGuideDialog(context, 'Lokatsiya');
        return;
      }
      if (!await Geolocator.isLocationServiceEnabled()) {
        if (mounted) _showMessage('Qurilmada GPS xizmatini yoqing');
        return;
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings:
            const LocationSettings(accuracy: LocationAccuracy.high),
      );
      if (!mounted) return;

      final rawLocations = state.userDetails!['locations'];
      final locations = rawLocations is List ? rawLocations : const [];
      OfficeLocation? activeLocation;
      double nearestDistance = double.infinity;
      for (final raw in locations) {
        final location = OfficeLocation.fromJson(raw);
        if (location == null) continue;
        final distance = HaversineUtil.calculateDistance(
          position.latitude,
          position.longitude,
          location.latitude,
          location.longitude,
        );
        if (distance < nearestDistance) nearestDistance = distance;
        if (distance <= location.radius && activeLocation == null) {
          activeLocation = location;
        }
      }

      if (activeLocation == null) {
        _showMessage(nearestDistance.isFinite
            ? 'Siz eng yaqin filialdan ${nearestDistance.round()} metr uzoqlikdasiz'
            : 'Sizga koordinatasi ko‘rsatilgan filial biriktirilmagan');
        return;
      }

      final currentStatus =
          state.userDetails?['on_work_status'] ?? user.onWorkStatus ?? 0;
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => LivenessScreen(
            type: '$currentStatus' == '1' ? 'out' : 'in',
            locationId: activeLocation!.id,
          ),
        ),
      );
      if (mounted) await ref.read(dashboardProvider.notifier).refresh();
    } catch (e) {
      if (mounted) _showMessage('GPS xatosi: $e');
    } finally {
      if (mounted) setState(() => _isActionLoading = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AppColors.warning),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final dashState = ref.watch(dashboardProvider);
    final user = authState.user;
    if (user == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      backgroundColor: Desk.paper,
      body: dashState.isLoading && dashState.userDetails == null
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: ref.read(dashboardProvider.notifier).refresh,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: Center(
                    child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 600),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ActionCard(
                            date: ref.watch(attendanceClockProvider)(),
                            onWorkStatus: user.onWorkStatus ?? 0,
                            details: dashState.userDetails,
                            firstIn: DateTime.tryParse(
                                    dashState.firstIn?.createdAt ?? '')
                                ?.toLocal(),
                            lastOut: DateTime.tryParse(
                                    dashState.lastOut?.createdAt ?? '')
                                ?.toLocal(),
                            isLoading: _isActionLoading,
                            hasLoadError: dashState.error != null,
                            onAction: _handleWorkAction,
                            onLogout: ref.read(authProvider.notifier).logout),
                        SafeArea(
                            top: false,
                            child: Padding(
                              padding:
                                  const EdgeInsets.fromLTRB(18, 20, 18, 24),
                              child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    if (dashState.isLoading)
                                      const LinearProgressIndicator(),
                                    if (dashState.error != null)
                                      Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(dashState.error!,
                                                style: const TextStyle(
                                                    color: AppColors.error)),
                                            TextButton(
                                                onPressed: ref
                                                    .read(dashboardProvider
                                                        .notifier)
                                                    .refresh,
                                                child: const Text(
                                                    'Qayta urinish')),
                                          ]),
                                    UserCard(
                                        user: user,
                                        details: dashState.userDetails),
                                    const SizedBox(height: 18),
                                    const Divider(height: 1, color: Desk.line),
                                    const SizedBox(height: 18),
                                    InOutList(logs: dashState.logs),
                                    const SizedBox(height: 18),
                                    Material(
                                        color: Desk.lavender,
                                        borderRadius: BorderRadius.circular(16),
                                        child: ListTile(
                                          shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(16)),
                                          leading: const Icon(
                                              Icons.calendar_month_outlined,
                                              color: Desk.night),
                                          title: Text('Oylik hisobot',
                                              style:
                                                  Desk.title(16, Desk.night)),
                                          trailing: const Icon(
                                              Icons.arrow_forward_rounded,
                                              color: Desk.night),
                                          onTap: () => Navigator.of(context)
                                              .push(MaterialPageRoute<void>(
                                                  builder: (_) =>
                                                      const MonthlyReportScreen())),
                                        )),
                                    const SizedBox(height: 10),
                                    Material(
                                        color: Desk.mint,
                                        borderRadius: BorderRadius.circular(16),
                                        child: ListTile(
                                          shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(16)),
                                          leading: const Icon(
                                              Icons.account_balance_wallet_outlined,
                                              color: Desk.night),
                                          title: Text('Mening oyligim',
                                              style:
                                                  Desk.title(16, Desk.night)),
                                          subtitle: const Text(
                                              'KPI, bonus va jarimalar'),
                                          trailing: const Icon(
                                              Icons.arrow_forward_rounded,
                                              color: Desk.night),
                                          onTap: () => Navigator.of(context)
                                              .push(MaterialPageRoute<void>(
                                                  builder: (_) =>
                                                      const MySalaryScreen())),
                                        )),
                                    const SizedBox(height: 10),
                                    Material(
                                        color: Desk.peach,
                                        borderRadius: BorderRadius.circular(16),
                                        child: ListTile(
                                          shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(16)),
                                          leading: const Icon(
                                              Icons.beach_access_outlined,
                                              color: Desk.night),
                                          title: Text('Dam olish so‘rovlari',
                                              style:
                                                  Desk.title(16, Desk.night)),
                                          trailing: const Icon(
                                              Icons.arrow_forward_rounded,
                                              color: Desk.night),
                                          onTap: () => Navigator.of(context)
                                              .push(MaterialPageRoute<void>(
                                                  builder: (_) =>
                                                      const DayOffScreen())),
                                        )),
                                  ]),
                            )),
                      ]),
                )),
              ),
            ),
    );
  }
}
