import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../bills/application/bill_providers.dart';
import '../../bills/domain/bill_repository.dart';

/// Formats an ISO `YYYY-MM-DD` date string into Vietnamese `dd/MM/yyyy` for display,
/// leaving non-ISO strings untouched.
String formatDateVi(String raw) {
  final s = raw.trim();
  if (RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(s)) {
    return '${s.substring(8, 10)}/${s.substring(5, 7)}/${s.substring(0, 4)}';
  }
  return raw;
}

/// Returns a clean user-facing Vietnamese error message without raw API error codes.
String friendlySearchStatsError(Object error, {required String fallback}) {
  if (error is ApiError && error.message.trim().isNotEmpty) {
    return error.message
        .replaceAll(RegExp(r'\s*\([A-Z0-9_]+\)\s*$'), '')
        .trim();
  }
  return fallback;
}

/// Home route respecting Guest Offline vs Authenticated mode.
String searchStatsHomeRoute(SessionState session) =>
    session.isGuest ? '/guest-home' : '/bills';

/// Checks whether the current route stack can pop safely.
bool canPopRoute(BuildContext context) =>
    GoRouter.maybeOf(context)?.canPop() ?? Navigator.of(context).canPop();

/// Pops when possible, otherwise navigates to [fallbackRoute] without trapping the user.
void popOrGo(BuildContext context, String fallbackRoute) {
  if (canPopRoute(context)) {
    context.pop();
  } else {
    context.go(fallbackRoute);
  }
}

/// Builds a safe AppBar that always provides a fallback [BackButton] when
/// `!canPopRoute(context)` (e.g. after `context.go` or deep link).
PreferredSizeWidget buildSearchStatsAppBar(
  BuildContext context, {
  required String title,
  String? fallbackRoute,
  List<Widget>? actions,
}) {
  final canPop = canPopRoute(context);
  final allowPop =
      ModalRoute.of(context)?.popDisposition != RoutePopDisposition.doNotPop;
  final showFallbackBack = !canPop && allowPop && fallbackRoute != null;

  return AppBar(
    leading: showFallbackBack
        ? BackButton(
            key: const Key('search-stats-fallback-back'),
            onPressed: () => context.go(fallbackRoute),
          )
        : null,
    title: Text(
      title,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    ),
    actions: actions,
  );
}

/// Self-contained page scaffold matching `BillPage` layout while adding
/// fallback back-navigation safety and optional pull-to-refresh.
class SearchStatsPage extends StatelessWidget {
  final String title;
  final List<Widget> children;
  final Widget? bottom;
  final List<Widget>? actions;
  final String? fallbackRoute;
  final Future<void> Function()? onRefresh;

  const SearchStatsPage({
    super.key,
    required this.title,
    required this.children,
    this.bottom,
    this.actions,
    this.fallbackRoute,
    this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    Widget list = ListView(
      physics: onRefresh != null ? const AlwaysScrollableScrollPhysics() : null,
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      children: children,
    );
    if (onRefresh != null) {
      list = RefreshIndicator(onRefresh: onRefresh!, child: list);
    }

    return Scaffold(
      appBar: buildSearchStatsAppBar(
        context,
        title: title,
        fallbackRoute: fallbackRoute,
        actions: actions,
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: list,
        ),
      ),
      bottomNavigationBar: bottom == null
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: bottom,
              ),
            ),
    );
  }
}
