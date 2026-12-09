import 'dart:typed_data';

import 'package:exma_mobile/core/session/session_state.dart';
import 'package:exma_mobile/features/bills/application/bill_providers.dart';
import 'package:exma_mobile/features/ocr/application/ocr_providers.dart';
import 'package:exma_mobile/features/ocr/data/receipt_image_memory_store.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(ReceiptImageMemoryStore.clearForTest);

  test('cancel releases acquisition; attached bytes survive scanner release',
      () {
    final bytes = Uint8List.fromList([1, 2, 3]);
    ReceiptImageMemoryStore.registerPickedBytes('cancel', bytes);
    ReceiptImageMemoryStore.releasePickedBytes('cancel');
    expect(ReceiptImageMemoryStore.getBytes('cancel'), isNull);
    ReceiptImageMemoryStore.registerPickedBytes('keep', bytes);
    ReceiptImageMemoryStore.attachToBill('user:a', 'bill', 'keep');
    ReceiptImageMemoryStore.releasePickedBytes('keep');
    expect(ReceiptImageMemoryStore.getBytes('keep'), bytes);
    expect(ReceiptImageMemoryStore.getBillImagePath('user:b', 'bill'), isNull);
    ReceiptImageMemoryStore.attachToBill('user:a', 'bill', 'replacement');
    expect(ReceiptImageMemoryStore.getBytes('keep'), isNull);
  });

  test('byte and image budgets bound previews and their backing buffers', () {
    final large = Uint8List(ReceiptImageMemoryStore.maxCachedBytes ~/ 2 + 1);
    ReceiptImageMemoryStore.registerPickedBytes('first', large);
    ReceiptImageMemoryStore.registerPickedBytes('second', large);
    expect(ReceiptImageMemoryStore.getBytes('first'), isNull);
    expect(ReceiptImageMemoryStore.getBytes('second')!.length, large.length);
    ReceiptImageMemoryStore.clear();
    for (var i = 0; i <= ReceiptImageMemoryStore.maxCachedImages; i++) {
      ReceiptImageMemoryStore.registerPickedBytes('$i', Uint8List(1));
    }
    expect(ReceiptImageMemoryStore.getBytes('0'), isNull);
    final backing = Uint8List(1000);
    ReceiptImageMemoryStore.registerPickedBytes(
        'view', Uint8List.sublistView(backing, 0, 1));
    expect(ReceiptImageMemoryStore.getBytes('view')!.buffer.lengthInBytes, 1);
  });

  test('bill mappings are bounded and tuple keys cannot collide', () {
    ReceiptImageMemoryStore.attachToBill('a|b', 'c', 'one');
    ReceiptImageMemoryStore.attachToBill('a', 'b|c', 'two');
    expect(ReceiptImageMemoryStore.getBillImagePath('a|b', 'c'), 'one');
    for (var i = 0; i < ReceiptImageMemoryStore.maxBillMappings; i++) {
      ReceiptImageMemoryStore.attachToBill('user:a', '$i', '$i');
    }
    expect(ReceiptImageMemoryStore.getBillImagePath('a|b', 'c'), isNull);
  });

  test('session changes clear originals and reject late picker bytes',
      () async {
    final container = ProviderContainer(overrides: [
      tokenStoreProvider.overrideWithValue(InMemoryTokenStore()),
    ]);
    addTearDown(container.dispose);
    container.read(receiptImageMemorySessionProvider);
    final notifier = container.read(sessionProvider.notifier);
    notifier.enterGuestMode();
    container.read(billSessionProvider);
    final generation = ReceiptImageMemoryStore.generation;
    ReceiptImageMemoryStore.registerPickedBytes('guest', Uint8List(1));
    ReceiptImageMemoryStore.attachToBill('guest:local', 'bill', 'guest');
    notifier.setNetworkOffline(true);
    container.read(billSessionProvider);
    expect(ReceiptImageMemoryStore.getBytes('guest'), isNotNull);
    await notifier.setAuthenticated(
        userId: 'a',
        displayName: 'A',
        email: 'a@example.com',
        accessToken: 'test');
    container.read(billSessionProvider);
    expect(ReceiptImageMemoryStore.getBytes('guest'), isNull);
    expect(ReceiptImageMemoryStore.getBillImagePath('guest:local', 'bill'),
        isNull);
    ReceiptImageMemoryStore.registerPickedBytes('late', Uint8List(1),
        generation: generation);
    expect(ReceiptImageMemoryStore.getBytes('late'), isNull);
    ReceiptImageMemoryStore.registerPickedBytes('account', Uint8List(1));
    await notifier.logout();
    container.read(billSessionProvider);
    expect(ReceiptImageMemoryStore.getBytes('account'), isNull);
  });
}
