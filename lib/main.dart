import 'package:material_ui/material_ui.dart';
import 'screens/alerts_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/schedule_screen.dart';
import 'state/reel_guard_controller.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ReelGuardApp());
}

class ReelGuardApp extends StatefulWidget {
  const ReelGuardApp({super.key, this.controller});

  final ReelGuardController? controller;

  @override
  State<ReelGuardApp> createState() => _ReelGuardAppState();
}

class _ReelGuardAppState extends State<ReelGuardApp>
    with WidgetsBindingObserver {
  late final ReelGuardController _controller;
  late final bool _ownsController;
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ownsController = widget.controller == null;
    _controller = widget.controller ?? ReelGuardController();
    _controller.initialize();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Automatically detect newly granted Accessibility/Overlay permissions
      _controller.refreshAll();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ReelGuard',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme(),
      home: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final titles = const [
            'ReelGuard',
            'Schedule & Blocking',
            'Limits & Alerts',
          ];

          return Scaffold(
            appBar: AppBar(
              title: Row(
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: AppColors.primarySoft,
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.5),
                      ),
                    ),
                    child: const Icon(
                      Icons.slow_motion_video_rounded,
                      color: AppColors.primary,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(titles[_selectedIndex]),
                ],
              ),
              actions: [
                IconButton(
                  tooltip: 'Refresh status',
                  onPressed: _controller.refreshAll,
                  icon: const Icon(
                    Icons.sync_rounded,
                    color: AppColors.textSecondary,
                    size: 20,
                  ),
                ),
              ],
            ),
            body: IndexedStack(
              index: _selectedIndex,
              children: [
                DashboardScreen(controller: _controller),
                ScheduleScreen(controller: _controller),
                AlertsScreen(controller: _controller),
              ],
            ),
            bottomNavigationBar: NavigationBar(
              selectedIndex: _selectedIndex,
              onDestinationSelected: (index) {
                setState(() => _selectedIndex = index);
              },
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.dashboard_outlined),
                  selectedIcon: Icon(Icons.dashboard_rounded),
                  label: 'Dashboard',
                ),
                NavigationDestination(
                  icon: Icon(Icons.calendar_month_outlined),
                  selectedIcon: Icon(Icons.calendar_month_rounded),
                  label: 'Schedule',
                ),
                NavigationDestination(
                  icon: Icon(Icons.notifications_outlined),
                  selectedIcon: Icon(Icons.notifications_rounded),
                  label: 'Limits & Alerts',
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
