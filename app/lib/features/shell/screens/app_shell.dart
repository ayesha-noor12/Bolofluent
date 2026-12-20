import 'package:flutter/material.dart';

import '../../../core/theme/app_motion.dart';
import '../../../core/widgets/bf_floating_nav.dart';
import '../../auth/data/auth_actions.dart';
import '../../home/home_screen.dart';
import '../../learning/screens/journey_screen.dart';
import '../shell_scope.dart';
import '../../peers/screens/peers_screen.dart';
import '../../practice/screens/practice_hub_screen.dart';
import '../../progress/screens/progress_screen.dart';
import '../../writing/writing_repository.dart';

/// The logged-in app: five tabs and the floating dark navigation pill (round icon buttons).
///
/// - Each tab keeps its state while you switch (it is hidden, not destroyed).
/// - A tab is built the first time it is opened, so it doesn't load data before it is needed.
/// - Screens pushed from a tab (lesson, quiz, writing …) go on the root navigator and cover the bar.
/// - Android back: on another tab → Home; on Home → the app may close.
class AppShell extends StatefulWidget {
  const AppShell({super.key, this.tabBuilders, this.auth});

  /// Tests pass 5 simple fake tabs (Home, Learn, Practice, Peers, Progress).
  final List<WidgetBuilder>? tabBuilders;
  /// Tests pass a fake, used by the default tabs; the app uses AuthService.instance.
  final AuthActions? auth;

  static const List<NavItem> items = [
    NavItem(icon: Icons.home_outlined, label: 'Home'),
    NavItem(icon: Icons.school_outlined, label: 'Learn'),
    NavItem(icon: Icons.mic_none_rounded, label: 'Practice'),
    NavItem(icon: Icons.people_outline_rounded, label: 'Peers'),
    NavItem(icon: Icons.insights_rounded, label: 'Progress'),
  ];

  static const int homeTab = 0;
  static const int learnTab = 1;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> with SingleTickerProviderStateMixin {
  int _index = AppShell.homeTab;
  final Set<int> _visited = {AppShell.homeTab};       // tabs built so far
  final _tabKeys = List.generate(AppShell.items.length, (_) => GlobalKey());

  /// Fade-in of the newly selected tab (the old one disappears at once → "fade through").
  late final AnimationController _fade;

  late final List<WidgetBuilder> _builders = widget.tabBuilders ??
      [
        (_) => HomeScreen(auth: widget.auth),
        (_) => JourneyScreen(isTab: true, auth: widget.auth),
        (_) => PracticeHubScreen(auth: widget.auth),
        (_) => PeersScreen(auth: widget.auth),
        (_) => ProgressScreen(auth: widget.auth, loadRecentWriting: () => writingRepository().history()),
      ];

  @override
  void initState() {
    super.initState();
    _fade = AnimationController(vsync: this, duration: AppMotion.base, value: 1);
  }

  @override
  void dispose() {
    _fade.dispose();
    super.dispose();
  }

  void _select(int index) {
    if (index == _index) return;
    setState(() {
      _index = index;
      _visited.add(index);
    });
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (still) {
      _fade.value = 1;
    } else {
      _fade.forward(from: 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ShellScope(
      openTab: _select,
      child: _shell(context),
    );
  }

  Widget _shell(BuildContext context) {
    return PopScope(
      canPop: _index == AppShell.homeTab,               // on Home, Back may close the app
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _select(AppShell.homeTab);        // elsewhere, Back goes to Home first
      },
      child: Scaffold(
        extendBody: true,                               // tabs scroll behind the floating bar
        body: FadeTransition(
          opacity: CurvedAnimation(parent: _fade, curve: AppMotion.standard),
          child: Stack(children: [
            for (var i = 0; i < _builders.length; i++)
              Positioned.fill(
                child: Offstage(
                  offstage: i != _index,                // hidden: not painted, not tappable
                  child: TickerMode(
                    enabled: i == _index,               // hidden tabs pause their animations
                    child: ExcludeFocus(
                      excluding: i != _index,
                      child: KeyedSubtree(
                        key: _tabKeys[i],
                        child: _visited.contains(i) ? _builders[i](context) : const SizedBox.shrink(),
                      ),
                    ),
                  ),
                ),
              ),
          ]),
        ),
        bottomNavigationBar: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
                BfFloatingNav.margin, 0, BfFloatingNav.margin, BfFloatingNav.margin),
            child: BfFloatingNav(
              items: AppShell.items,
              currentIndex: _index,
              onSelected: _select,
            ),
          ),
        ),
      ),
    );
  }
}
