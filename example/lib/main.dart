import 'package:flutter/material.dart';
import 'package:ghost_app_bar/ghost_app_bar.dart';

void main() => runApp(const ExampleApp());

/// Three demos, one per tab:
///
/// * **Library** — the default gradient scrim with custom title widgets and a
///   light / dark toggle.
/// * **Gallery** — frosted-glass blur, a centered title, and a bar that hides
///   while you scroll down.
/// * **Inbox** — a search field that sticks under the bar, plus
///   pull-to-refresh.
class ExampleApp extends StatefulWidget {
  const ExampleApp({super.key});

  @override
  State<ExampleApp> createState() => _ExampleAppState();
}

class _ExampleAppState extends State<ExampleApp> {
  bool _dark = false;
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.light,
        colorSchemeSeed: Colors.indigo,
      ),
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        colorSchemeSeed: Colors.indigo,
      ),
      themeMode: _dark ? ThemeMode.dark : ThemeMode.light,
      home: Scaffold(
        extendBody: true,
        body: IndexedStack(
          index: _tab,
          children: [
            LibraryDemo(
              dark: _dark,
              onToggleTheme: () => setState(() => _dark = !_dark),
            ),
            const GalleryDemo(),
            const InboxDemo(),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: (i) => setState(() => _tab = i),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.folder_outlined),
              selectedIcon: Icon(Icons.folder),
              label: 'Library',
            ),
            NavigationDestination(
              icon: Icon(Icons.photo_outlined),
              selectedIcon: Icon(Icons.photo),
              label: 'Gallery',
            ),
            NavigationDestination(
              icon: Icon(Icons.inbox_outlined),
              selectedIcon: Icon(Icons.inbox),
              label: 'Inbox',
            ),
          ],
        ),
      ),
    );
  }
}

// ─── 1. Library: gradient scrim, custom title widgets ──────────────────────

class LibraryDemo extends StatelessWidget {
  const LibraryDemo({
    super.key,
    required this.dark,
    required this.onToggleTheme,
  });

  final bool dark;
  final VoidCallback onToggleTheme;

  @override
  Widget build(BuildContext context) {
    return GhostAppBarScaffold.children(
      // The expanded header is any widget, not just a string.
      largeTitle: const _Header(),
      // So is the content that fades into the collapsed bar.
      compactTitle: Row(
        children: [
          const Icon(Icons.folder_rounded, size: 20),
          const SizedBox(width: 8),
          Text('Library', style: Theme.of(context).textTheme.titleMedium),
        ],
      ),
      leading: const CircleAvatar(
        radius: 18,
        child: Icon(Icons.person, size: 20),
      ),
      actions: [
        IconButton(
          icon: Icon(dark ? Icons.light_mode : Icons.dark_mode),
          onPressed: onToggleTheme,
        ),
        IconButton(icon: const Icon(Icons.search), onPressed: () {}),
      ],
      children: [
        for (var i = 0; i < 40; i++)
          ListTile(
            leading: const CircleAvatar(child: Icon(Icons.article)),
            title: Text('Document $i'),
            subtitle: const Text('Edited 2 days ago'),
          ),
      ],
    );
  }
}

/// Shows that the expanded header can be any widget — here a heading with a
/// subtitle rather than a single line of text.
class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Library',
          style: theme.textTheme.headlineMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 2),
        Text(
          '40 documents · 2 shared',
          style: theme.textTheme.bodyMedium
              ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
      ],
    );
  }
}

// ─── 2. Gallery: blur, centered title, hide on scroll ──────────────────────

class GalleryDemo extends StatelessWidget {
  const GalleryDemo({super.key});

  static const _palettes = [
    [Color(0xFFFF6B6B), Color(0xFFFFD93D)],
    [Color(0xFF6BCB77), Color(0xFF4D96FF)],
    [Color(0xFF845EC2), Color(0xFFFF9671)],
    [Color(0xFF00C9A7), Color(0xFF0081CF)],
    [Color(0xFFF9F871), Color(0xFFFF6F91)],
    [Color(0xFF2C73D2), Color(0xFF00C2A8)],
  ];

  static const _icons = [
    Icons.landscape,
    Icons.pets,
    Icons.local_florist,
    Icons.beach_access,
    Icons.wb_sunny,
    Icons.directions_bike,
  ];

  @override
  Widget build(BuildContext context) {
    return GhostAppBarScaffold(
      title: 'Gallery',
      scrimStyle: GhostScrimStyle.blur,
      centerTitle: true,
      hideOnScroll: true,
      leading: IconButton(icon: const Icon(Icons.menu), onPressed: () {}),
      actions: [
        IconButton(icon: const Icon(Icons.add_a_photo), onPressed: () {}),
      ],
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 4,
              crossAxisSpacing: 4,
            ),
            delegate: SliverChildBuilderDelegate(
              childCount: 60,
              (context, i) => DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(6),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: _palettes[i % _palettes.length],
                  ),
                ),
                child: Center(
                  child: Icon(
                    _icons[(i * 5) % _icons.length],
                    color: Colors.white.withValues(alpha: 0.85),
                    size: 36,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ─── 3. Inbox: sticky search field, pull to refresh ────────────────────────

class InboxDemo extends StatefulWidget {
  const InboxDemo({super.key});

  @override
  State<InboxDemo> createState() => _InboxDemoState();
}

class _InboxDemoState extends State<InboxDemo> {
  static const _senders = [
    'Aisha',
    'Omar',
    'Fatima',
    'Yusuf',
    'Maryam',
    'Bilal',
    'Zainab',
    'Hamza',
  ];
  static const _subjects = [
    'Design review notes',
    'Release 0.3.0 is out 🎉',
    'Lunch on Friday?',
    'Invoice for November',
    'New build ready for testing',
    'Quick question about the API',
  ];

  int _unread = 3;

  Future<void> _refresh() async {
    await Future<void>.delayed(const Duration(seconds: 1));
    if (mounted) setState(() => _unread++);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GhostAppBarScaffold.children(
      title: 'Inbox',
      onRefresh: _refresh,
      actions: [
        IconButton(icon: const Icon(Icons.edit_outlined), onPressed: () {}),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(68),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: SearchBar(
            hintText: 'Search mail',
            leading: const Icon(Icons.search),
            elevation: const WidgetStatePropertyAll(0),
            backgroundColor: WidgetStatePropertyAll(
              theme.colorScheme.surfaceContainerHighest,
            ),
          ),
        ),
      ),
      children: [
        for (var i = 0; i < 30; i++)
          ListTile(
            leading: CircleAvatar(
              backgroundColor: theme.colorScheme.primaryContainer,
              child: Text(_senders[i % _senders.length][0]),
            ),
            title: Text(
              _senders[i % _senders.length],
              style: TextStyle(
                fontWeight: i < _unread ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
            subtitle: Text(
              _subjects[i % _subjects.length],
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: Text(
              '${9 + i % 3}:${(i * 7 % 60).toString().padLeft(2, '0')}',
            ),
          ),
      ],
    );
  }
}
