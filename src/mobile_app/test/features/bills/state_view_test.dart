import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:exma_mobile/core/widgets/async_state_view.dart';

void main() {
  testWidgets('FE1 renders all states and explicit retry action',
      (tester) async {
    var retries = 0;
    Future<void> show(ViewState state, {bool offline = false}) =>
        tester.pumpWidget(MaterialApp(
            home: Scaffold(
                body: AsyncStateView(
                    state: state,
                    isOffline: offline,
                    onRetry: () => retries++,
                    child: const Text('H01')))));
    await show(ViewState.loading);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await show(ViewState.empty);
    expect(find.text('Chưa có hóa đơn'), findsOneWidget);
    await show(ViewState.error);
    await tester.tap(find.text('Thử lại'));
    expect(retries, 1);
    await show(ViewState.uncertain);
    expect(retries, 1);
    await tester.tap(find.text('Kiểm tra trạng thái'));
    expect(retries, 2);
    await show(ViewState.success, offline: true);
    expect(find.text('H01'), findsOneWidget);
    expect(find.textContaining('Ngoại tuyến'), findsOneWidget);
  });
}
