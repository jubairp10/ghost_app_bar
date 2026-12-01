import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ghost_app_bar/ghost_app_bar.dart';

void main() {
  Widget wrap(Widget child) => MaterialApp(home: Scaffold(body: child));

  testWidgets('shows large title, compact title hidden initially',
      (tester) async {
    await tester.pumpWidget(wrap(
      GhostAppBarScaffold.children(
        title: 'Chats',
        children: [
          for (var i = 0; i < 50; i++)
            SizedBox(height: 60, child: Text('Item $i'))
        ],
      ),
    ));

    // Title appears twice (large + compact); compact is at opacity 0.
    expect(find.text('Chats'), findsNWidgets(2));
    final opacity = tester.widget<AnimatedOpacity>(
      find.ancestor(
        of: find.text('Chats').last,
        matching: find.byType(AnimatedOpacity),
      ),
    );
    expect(opacity.opacity, 0);
  });

  testWidgets('compact title fades in after scrolling past collapseOffset',
      (tester) async {
    await tester.pumpWidget(wrap(
      GhostAppBarScaffold.children(
        title: 'Chats',
        children: [
          for (var i = 0; i < 50; i++)
            SizedBox(height: 60, child: Text('Item $i'))
        ],
      ),
    ));

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -200));
    await tester.pumpAndSettle();

    final opacity = tester.widget<AnimatedOpacity>(
      find.ancestor(
        of: find.text('Chats').last,
        matching: find.byType(AnimatedOpacity),
      ),
    );
    expect(opacity.opacity, 1);
  });

  testWidgets('titles default to theme colors, not hardcoded white',
      (tester) async {
    final theme = ThemeData(brightness: Brightness.light);
    await tester.pumpWidget(MaterialApp(
      theme: theme,
      home: Scaffold(
        body: GhostAppBarScaffold.children(
          title: 'Chats',
          children: const [SizedBox(height: 10)],
        ),
      ),
    ));

    final large = tester.widget<Text>(find.text('Chats').first);
    expect(large.style!.color, theme.colorScheme.onSurface);
    expect(large.style!.color, isNot(Colors.white));
  });

  testWidgets('explicit scrimColor and styles still win over the theme',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: GhostAppBarScaffold.children(
          title: 'Chats',
          scrimColor: const Color(0xFF06140A),
          largeTitleStyle: const TextStyle(color: Colors.white),
          children: const [SizedBox(height: 10)],
        ),
      ),
    ));

    final large = tester.widget<Text>(find.text('Chats').first);
    expect(large.style!.color, Colors.white);
  });

  testWidgets('custom largeTitle and compactTitle widgets replace the text',
      (tester) async {
    await tester.pumpWidget(wrap(
      GhostAppBarScaffold.children(
        largeTitle: const Icon(Icons.dashboard),
        compactTitle: const Icon(Icons.dashboard_outlined),
        children: const [SizedBox(height: 10)],
      ),
    ));

    expect(find.byIcon(Icons.dashboard), findsOneWidget);
    expect(find.byIcon(Icons.dashboard_outlined), findsOneWidget);
  });

  testWidgets('a title string still fills in a missing custom widget',
      (tester) async {
    await tester.pumpWidget(wrap(
      GhostAppBarScaffold.children(
        title: 'Settings',
        largeTitle: const Icon(Icons.settings),
        children: const [SizedBox(height: 10)],
      ),
    ));

    // Large title is the icon; compact falls back to the title text.
    expect(find.byIcon(Icons.settings), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
  });

  test('asserts when neither a title nor both custom widgets are given', () {
    expect(
      () => GhostAppBarScaffold.children(
        largeTitle: const Icon(Icons.abc),
        children: const [],
      ),
      throwsAssertionError,
    );
  });

  testWidgets('renders leading and actions', (tester) async {
    await tester.pumpWidget(wrap(
      GhostAppBarScaffold.children(
        title: 'T',
        leading: const Icon(Icons.arrow_back),
        actions: const [Icon(Icons.search)],
        children: const [SizedBox(height: 10)],
      ),
    ));

    expect(find.byIcon(Icons.arrow_back), findsOneWidget);
    expect(find.byIcon(Icons.search), findsOneWidget);
  });

  List<Widget> items() => [
        for (var i = 0; i < 50; i++)
          SizedBox(height: 60, child: Text('Item $i'))
      ];

  testWidgets('hidden compact title ignores taps and is not announced',
      (tester) async {
    var taps = 0;
    await tester.pumpWidget(wrap(
      GhostAppBarScaffold.children(
        largeTitle: const Text('Big'),
        compactTitle: TextButton(
          onPressed: () => taps++,
          child: const Text('Small'),
        ),
        children: items(),
      ),
    ));

    await tester.tap(find.text('Small'), warnIfMissed: false);
    expect(taps, 0);
    expect(find.bySemanticsLabel('Small'), findsNothing);

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -200));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Small'));
    expect(taps, 1);
  });

  testWidgets('blur style uses a BackdropFilter; gradient does not',
      (tester) async {
    await tester.pumpWidget(wrap(
      GhostAppBarScaffold.children(title: 'T', children: items()),
    ));
    expect(find.byType(BackdropFilter), findsNothing);

    await tester.pumpWidget(wrap(
      GhostAppBarScaffold.children(
        title: 'T',
        scrimStyle: GhostScrimStyle.blur,
        children: items(),
      ),
    ));
    expect(find.byType(BackdropFilter), findsOneWidget);
    // The frosted area spans the full width (it once collapsed to 0 px).
    expect(
      tester.getSize(find.byType(BackdropFilter)).width,
      tester.getSize(find.byType(Scaffold)).width,
    );
  });

  testWidgets('pull to refresh calls onRefresh', (tester) async {
    var refreshed = 0;
    await tester.pumpWidget(wrap(
      GhostAppBarScaffold.children(
        title: 'T',
        onRefresh: () async => refreshed++,
        children: items(),
      ),
    ));

    await tester.fling(find.text('Item 1'), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();
    expect(refreshed, 1);
  });

  testWidgets('no RefreshIndicator without onRefresh', (tester) async {
    await tester.pumpWidget(wrap(
      GhostAppBarScaffold.children(title: 'T', children: items()),
    ));
    expect(find.byType(RefreshIndicator), findsNothing);
  });

  testWidgets('bottom sits under the large title, then sticks to the bar',
      (tester) async {
    await tester.pumpWidget(wrap(
      GhostAppBarScaffold.children(
        title: 'T',
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(48),
          child: Text('Search'),
        ),
        children: items(),
      ),
    ));
    await tester.pump(); // large title measured

    final double start = tester.getTopLeft(find.text('Search')).dy;
    expect(start, greaterThan(64 + 6));

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('Search')).dy, 64);
  });

  testWidgets('centerTitle centers the compact title in the bar',
      (tester) async {
    await tester.pumpWidget(wrap(
      GhostAppBarScaffold.children(
        title: 'Centered',
        centerTitle: true,
        leading: const Icon(Icons.arrow_back),
        actions: const [Icon(Icons.search), Icon(Icons.more_vert)],
        children: items(),
      ),
    ));

    final double width = tester.getSize(find.byType(Scaffold)).width;
    expect(tester.getCenter(find.text('Centered').last).dx, width / 2);
  });

  testWidgets('hideOnScroll hides the bar going down, shows it going up',
      (tester) async {
    await tester.pumpWidget(wrap(
      GhostAppBarScaffold.children(
        title: 'T',
        hideOnScroll: true,
        children: items(),
      ),
    ));

    double slide() =>
        tester.widget<AnimatedSlide>(find.byType(AnimatedSlide)).offset.dy;
    expect(slide(), 0);

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(slide(), lessThan(0));

    await tester.drag(find.byType(CustomScrollView), const Offset(0, 100));
    await tester.pumpAndSettle();
    expect(slide(), 0);
  });

  testWidgets('bar stays put by default', (tester) async {
    await tester.pumpWidget(wrap(
      GhostAppBarScaffold.children(title: 'T', children: items()),
    ));
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(
      tester.widget<AnimatedSlide>(find.byType(AnimatedSlide)).offset.dy,
      0,
    );
  });

  testWidgets('a small scroll back up does not bring a hidden bar back',
      (tester) async {
    await tester.pumpWidget(wrap(
      GhostAppBarScaffold.children(
        title: 'T',
        hideOnScroll: true,
        children: items(),
      ),
    ));
    double slide() =>
        tester.widget<AnimatedSlide>(find.byType(AnimatedSlide)).offset.dy;

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -600));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 10));
    await tester.pumpAndSettle();
    expect(slide(), lessThan(0));
  });
}
