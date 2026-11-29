/// The app's frame: a top bar with the settings button, and the menu drawer (tap ☰ or swipe in from
/// the left edge) that switches between the pages.
library;

import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import 'pages/flip_page.dart';
import 'pages/menu_page.dart';
import 'pages/position_grid_page.dart';
import 'pages/stack_page.dart';
import 'pages/statistics_page.dart';
import 'settings_sheet.dart';

/// A top-level page. Add one by adding an entry to [_pages].
class _Page {
  const _Page(this.label, this.icon, this.build);

  final String label;
  final IconData icon;
  final Widget Function() build;
}

final _pages = <_Page>[
  _Page('Practice', Icons.style_outlined, () => const MenuPage()),
  _Page('Stack', Icons.view_module_outlined, () => const StackPage()),
  _Page('Grid', Icons.grid_on, () => const PositionGridPage()),
  _Page('Statistics', Icons.insights_outlined, () => const StatisticsPage()),
  _Page('Flip', Icons.flip_outlined, () => const FlipPage()),
];

final _webApp = Uri.parse('https://erencan-02.github.io/Mnemonica/');
final _source = Uri.parse('https://github.com/erencan-02/Mnemonica-Mobile');

class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _selected = 0;

  @override
  Widget build(BuildContext context) {
    final page = _pages[_selected];
    return Scaffold(
      appBar: AppBar(title: Text(_selected == 0 ? 'Mnemonica' : page.label), actions: const [SettingsButton()]),
      // A wide edge to swipe the menu in from, as in native apps.
      drawerEdgeDragWidth: 40,
      drawer: NavigationDrawer(
        selectedIndex: _selected,
        onDestinationSelected: (index) {
          setState(() => _selected = index);
          Navigator.of(context).pop();
        },
        children: [
          const _DrawerHeader(),
          for (final page in _pages) NavigationDrawerDestination(icon: Icon(page.icon), label: Text(page.label)),
          const Padding(padding: EdgeInsets.fromLTRB(28, 16, 28, 8), child: Divider()),
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 28),
            leading: const Icon(Icons.language),
            title: const Text('Web version'),
            onTap: () => launchUrl(_webApp, mode: LaunchMode.externalApplication),
          ),
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 28),
            leading: const Icon(Icons.code),
            title: const Text('Source on GitHub'),
            onTap: () => launchUrl(_source, mode: LaunchMode.externalApplication),
          ),
          const _Version(),
        ],
      ),
      // Each page keeps its state while another is shown.
      body: IndexedStack(index: _selected, children: [for (final page in _pages) page.build()]),
    );
  }
}

class _DrawerHeader extends StatelessWidget {
  const _DrawerHeader();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 20, 16, 16),
      child: Row(
        spacing: 12,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.asset('assets/icon/icon.png', width: 40, height: 40),
          ),
          Text('Mnemonica', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}

class _Version extends StatelessWidget {
  const _Version();

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: PackageInfo.fromPlatform(),
    builder: (context, snapshot) => Padding(
      padding: const EdgeInsets.fromLTRB(28, 8, 28, 16),
      child: Text(
        snapshot.hasData ? 'Version ${snapshot.data!.version} (${snapshot.data!.buildNumber})' : '',
        style: Theme.of(context).textTheme.bodySmall,
      ),
    ),
  );
}
