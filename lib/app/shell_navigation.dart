import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Previously visited bottom-nav tab paths, most recent last.
final shellHistoryProvider = StateProvider<List<String>>((ref) => const []);

/// Switches bottom-nav tabs while remembering the tab we came from so the
/// header back button can return to it.
void shellGoToTab(BuildContext context, WidgetRef ref, String path) {
  final currentPath = GoRouterState.of(context).uri.path;
  if (currentPath == path) return;
  final history = ref.read(shellHistoryProvider);
  ref.read(shellHistoryProvider.notifier).state = [...history, currentPath];
  context.go(path);
}

/// Pops pushed routes when possible; otherwise walks back through bottom-nav
/// history, falling back to Home.
void shellGoBack(BuildContext context, WidgetRef ref) {
  if (context.canPop()) {
    context.pop();
    return;
  }
  final history = ref.read(shellHistoryProvider);
  if (history.isNotEmpty) {
    final previous = history.last;
    ref.read(shellHistoryProvider.notifier).state = history.sublist(
      0,
      history.length - 1,
    );
    context.go(previous);
    return;
  }
  context.go('/home');
}
