import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'router.dart';
import 'theme.dart';

class BillsApp extends ConsumerWidget {
  const BillsApp({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp.router(
      title: 'ExMa',
      debugShowCheckedModeBanner: false,
      theme: exmaTheme(),
      routerConfig: ref.watch(billRouterProvider));
}
