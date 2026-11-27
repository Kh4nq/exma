import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'exma_local_db.dart';
import 'local_bill_image_store.dart';

final exmaLocalDbProvider = Provider<ExmaLocalDb>((ref) {
  final db = ExmaLocalDb();
  ref.onDispose(db.close);
  return db;
});

final localBillImageStoreProvider = Provider<LocalBillImageStore>(
  (ref) => SqliteLocalBillImageStore(ref.watch(exmaLocalDbProvider)),
);

final accountReadCacheProvider = Provider<AccountReadCacheStore>(
  (ref) => AccountReadCacheStore(ref.watch(exmaLocalDbProvider)),
);
