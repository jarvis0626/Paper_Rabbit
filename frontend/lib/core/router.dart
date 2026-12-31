import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../features/bookmarks_screen.dart';
import '../features/library/suggestions_screen.dart';
import '../features/graph_screen.dart';
import '../features/home_screen.dart';
import '../features/papers/presentation/paper_details_screen.dart';
import '../features/search_screen.dart';

final router = GoRouter(
  initialLocation: '/home',
  routes: [
    GoRoute(path: '/', redirect: (context, state) => '/home'),
    GoRoute(path: '/bookmarks', redirect: (context, state) => '/library'),
    ShellRoute(
      builder: (context, state, child) =>
          AppShell(location: state.uri.path, child: child),
      routes: [
        GoRoute(path: '/home', builder: (context, state) => const HomeScreen()),
        GoRoute(
          path: '/search',
          builder: (context, state) =>
              SearchScreen(initialQuery: state.uri.queryParameters['q']),
        ),
        GoRoute(
          path: '/library',
          builder: (context, state) => const BookmarksScreen(),
        ),
        GoRoute(
          path: '/library/suggestions',
          builder: (context, state) => const SuggestionsScreen(),
        ),
        GoRoute(
          path: '/graph',
          builder: (context, state) => const GraphScreen(),
        ),
        GoRoute(
          path: '/graph/:paperId',
          builder: (context, state) =>
              GraphScreen(paperId: state.pathParameters['paperId']),
        ),
        GoRoute(
          path: '/papers/:paperId',
          builder: (context, state) =>
              PaperDetailsScreen(paperId: state.pathParameters['paperId']!),
        ),
      ],
    ),
  ],
);

/// Bottom tab bar shared by every screen, so each section is one tap away.
class AppShell extends StatelessWidget {
  const AppShell({required this.location, required this.child, super.key});

  final String location;
  final Widget child;

  static const _tabs = [
    (
      path: '/home',
      label: 'Home',
      icon: Icons.home_outlined,
      selected: Icons.home,
    ),
    (
      path: '/search',
      label: 'Search',
      icon: Icons.search,
      selected: Icons.search,
    ),
    (
      path: '/graph',
      label: 'Graph',
      icon: Icons.account_tree_outlined,
      selected: Icons.account_tree,
    ),
    (
      path: '/library',
      label: 'Library',
      icon: Icons.bookmarks_outlined,
      selected: Icons.bookmarks,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    // Paper details belong to whichever tab opened them; default to Search.
    final index = _tabs.indexWhere((tab) => location.startsWith(tab.path));
    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: index < 0 ? 1 : index,
        onDestinationSelected: (i) => context.go(_tabs[i].path),
        destinations: [
          for (final tab in _tabs)
            NavigationDestination(
              icon: Icon(tab.icon),
              selectedIcon: Icon(tab.selected),
              label: tab.label,
            ),
        ],
      ),
    );
  }
}
