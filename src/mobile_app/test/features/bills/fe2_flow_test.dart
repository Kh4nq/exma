import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:exma_mobile/app/bills_app.dart';
import 'package:exma_mobile/app/router.dart';
import 'package:exma_mobile/features/bills/application/bill_editor_controller.dart';
import 'package:exma_mobile/features/bills/application/bill_providers.dart';
import 'package:exma_mobile/features/bills/data/bill_fixtures.dart';
import 'package:exma_mobile/features/bills/data/mock_bill_repository.dart';
import 'package:exma_mobile/features/bills/domain/bill_repository.dart';
import 'package:exma_mobile/features/smart_ai/domain/suggestions.dart';

const _writeTestScreenshots = bool.fromEnvironment(
  'EXMA_WRITE_TEST_SCREENSHOTS',
  defaultValue: false,
);

const participants = [
  BillParticipant(BillFixtures.an, 'An'),
  BillParticipant(BillFixtures.binh, 'Bình'),
  BillParticipant(BillFixtures.chi, 'Chi')
];
const groups = [BillGroup(BillFixtures.groupId, 'Nhà chung', participants)];
Future<ProviderContainer> start(WidgetTester t,
    {MockBillRepository? repo,
    String location = '/bills/new',
    bool guest = false,
    CategoryClassifier? classifier,
    BeneficiarySuggester? suggester}) async {
  t.view.physicalSize = const Size(480, 1100);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  final router = createBillRouter(initialLocation: location);
  addTearDown(router.dispose);
  await t.pumpWidget(ProviderScope(overrides: [
    billRepositoryProvider.overrideWithValue(repo ?? MockBillRepository()),
    billRouterProvider.overrideWithValue(router),
    billSessionProvider.overrideWithValue(SessionState(
        mode: guest ? AppMode.guestOffline : AppMode.authenticated,
        userId: guest ? 'guest_0001' : BillFixtures.an,
        displayName: 'An')),
    billParticipantsProvider.overrideWithValue(
        guest ? const [BillParticipant('guest_0001', 'An')] : participants),
    billGroupsProvider.overrideWithValue(guest ? const [] : groups),
    if (classifier != null)
      categoryClassifierProvider.overrideWithValue(classifier),
    if (suggester != null)
      beneficiarySuggesterProvider.overrideWithValue(suggester)
  ], child: const BillsApp()));
  await t.pumpAndSettle();
  return ProviderScope.containerOf(t.element(find.byType(BillsApp)));
}

Future<void> tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.tap(f);
  await t.pumpAndSettle();
}

Future<void> info(WidgetTester t, {String scope = 'DIRECT'}) async {
  await t.enterText(find.byKey(const Key('bill-title')), 'Bữa tối nhà mình');
  await t.enterText(find.byKey(const Key('bill-merchant')), 'Quán Nhà');
  await t.enterText(find.byKey(const Key('bill-date')), '2026-11-07');
  if (scope != 'PERSONAL')
    await tap(t, find.text(scope == 'GROUP' ? 'Nhóm' : 'Chia trực tiếp'));
  await tap(t, find.byKey(const Key('next-step')));
}

Future<void> addItem(WidgetTester t, String name, int price, String quantity,
    List<String> people) async {
  await tap(t, find.byKey(const Key('add-item')));
  await t.enterText(find.byKey(const Key('item-name')), name);
  await t.enterText(find.byKey(const Key('item-price')), price.toString());
  await t.enterText(find.byKey(const Key('item-quantity')), quantity);
  await t.pump();
  for (final p in people) {
    await tap(t, find.widgetWithText(CheckboxListTile, p));
  }
  await tap(t, find.byKey(const Key('save-item')));
}

class TimeoutRepo extends MockBillRepository {
  final bool afterCommit;
  final keys = <String>[];
  int reads = 0;
  TimeoutRepo({this.afterCommit = false});
  @override
  Future<DataEnvelope<BillDetail>> getBillDetail(String id) {
    reads++;
    return super.getBillDetail(id);
  }

  @override
  Future<BillDetail> confirmBill(String id,
      {required int expectedVersion, required String idempotencyKey}) async {
    keys.add(idempotencyKey);
    if (keys.length == 1) {
      if (afterCommit)
        await super.confirmBill(id,
            expectedVersion: expectedVersion, idempotencyKey: idempotencyKey);
      throw NetworkUncertainException(
          idempotencyKey: idempotencyKey,
          endpoint: '/bills/$id/confirm',
          message: 'timeout');
    }
    return super.confirmBill(id,
        expectedVersion: expectedVersion, idempotencyKey: idempotencyKey);
  }
}

class SuggestAll implements BeneficiarySuggester {
  @override
  Future<BeneficiarySuggestion?> suggest(
          {required String itemName,
          required String scopeNamespace,
          String? groupId,
          required List<String> allowedParticipantIds}) async =>
      BeneficiarySuggestion(
          beneficiaryIds: allowedParticipantIds,
          matchCount: 3,
          reasonText: 'Ba người từng dùng món này');
}

class FoodClassifier implements CategoryClassifier {
  @override
  CategorySuggestion classify(String itemName) => const CategorySuggestion(
      categoryCode: 'FOOD_DRINK', displayName: 'Ăn uống', isFallback: false);
}

void main() {
  testWidgets(
      'H01 manual three items, shares 90/180/90, confirm and locked detail',
      (t) async {
    final c = await start(t);
    await info(t, scope: 'GROUP');
    await addItem(t, 'Pizza', 180000, '1', ['An', 'Bình', 'Chi']);
    await addItem(t, 'Mì', 120000, '1', ['Bình']);
    await addItem(t, 'Nước', 20000, '3', ['An', 'Chi']);
    await tap(t, find.byKey(const Key('next-step')));
    expect(find.text('360.000 đ'), findsOneWidget);
    expect(find.text('90.000 đ'), findsWidgets);
    expect(find.text('180.000 đ'), findsWidgets);
    final editor = c.read(billEditorProvider('new'));
    expect(editor.consumed, {
      BillFixtures.an: 90000,
      BillFixtures.binh: 180000,
      BillFixtures.chi: 90000
    });
    await tap(t, find.text('Chốt hóa đơn'));
    expect(find.text('Chi tiết hóa đơn'), findsOneWidget);
    expect(find.text('Đã xác nhận'), findsOneWidget);
    expect(find.text('Đã khóa chỉnh sửa tài chính'), findsNothing);
    expect(find.text('Sửa bản nháp'), findsNothing);
    expect(
        editor.confirmed!.obligations.map((o) => o.originalAmountVnd).toList(),
        [180000, 90000]);
  });
  testWidgets(
      '100000 / 3 renders correct remainder in beneficiary picker and review',
      (t) async {
    await start(t);
    await info(t);
    await tap(t, find.byKey(const Key('add-item')));
    await t.enterText(find.byKey(const Key('item-name')), 'Chia ba');
    await t.enterText(find.byKey(const Key('item-price')), '100000');
    for (final p in ['An', 'Bình', 'Chi']) {
      await tap(t, find.widgetWithText(CheckboxListTile, p));
    }
    expect(find.text('33.334 đ'), findsOneWidget);
    expect(find.text('33.333 đ'), findsNWidgets(2));
    expect(find.textContaining('Phần lẻ 1 đ'), findsOneWidget);
    await tap(t, find.byKey(const Key('save-item')));
    await tap(t, find.byKey(const Key('next-step')));
    expect(find.text('33.334 đ'), findsWidgets);
  });
  testWidgets('PERSONAL locks owner selection and confirms without debt',
      (t) async {
    final repo = MockBillRepository();
    final c = await start(t, repo: repo);
    await info(t, scope: 'PERSONAL');
    await addItem(t, 'Đi chợ', 500000, '1', []);
    await tap(t, find.byKey(const Key('next-step')));
    expect(find.text('Không phát sinh nợ'), findsOneWidget);
    final editor = c.read(billEditorProvider('new'));
    await tap(t, find.text('Chốt hóa đơn'));
    expect(editor.confirmed!.obligations, isEmpty);
    expect(editor.confirmed!.participantSummaries.single.consumedVnd, 500000);
  });
  testWidgets(
      'empty bill cannot confirm, invalid negative price and fractional VND cannot save',
      (t) async {
    await start(t);
    await info(t, scope: 'PERSONAL');
    await tap(t, find.byKey(const Key('next-step')));
    expect(t.widget<FilledButton>(find.byKey(const Key('next-step'))).onPressed,
        isNull);
    await tap(t, find.text('Quay lại'));
    await tap(t, find.byKey(const Key('add-item')));
    await t.enterText(find.byKey(const Key('item-name')), 'Món');
    await t.enterText(find.byKey(const Key('item-price')), '-1');
    await t.pump();
    expect(t.widget<FilledButton>(find.byKey(const Key('save-item'))).onPressed,
        isNull);
    await t.enterText(find.byKey(const Key('item-price')), '10001');
    await t.enterText(find.byKey(const Key('item-quantity')), '0.3333');
    await t.pump();
    expect(t.widget<FilledButton>(find.byKey(const Key('save-item'))).onPressed,
        isNull);
    await t.enterText(find.byKey(const Key('item-price')), '50000');
    await t.enterText(find.byKey(const Key('item-quantity')), '0.5');
    await t.pump();
    expect(find.text('25.000 đ'), findsNWidgets(2));
    expect(t.widget<FilledButton>(find.byKey(const Key('save-item'))).onPressed,
        isNotNull);
  });
  for (final after in [false, true]) {
    testWidgets(
        'timeout ${after ? 'after' : 'before'} commit: UI60 reconciles without a new key',
        (t) async {
      final repo = TimeoutRepo(afterCommit: after);
      final container = await start(t, repo: repo);
      await info(t, scope: 'PERSONAL');
      await addItem(t, 'Cà phê', 60000, '1', []);
      await tap(t, find.byKey(const Key('next-step')));
      await tap(t, find.text('Chốt hóa đơn'));
      expect(find.text('Chưa rõ kết quả xác nhận'), findsOneWidget);
      final editor = container.read(billEditorProvider('new'));
      final key = editor.confirmKey;
      expect(key, repo.keys.first);
      expect(editor.locked, isTrue);
      await tap(t, find.text('Kiểm tra trạng thái'));
      expect(find.text('Chi tiết hóa đơn'), findsOneWidget);
      expect(repo.keys.every((k) => k == key), isTrue);
      expect(repo.keys.length, after ? 1 : 2);
      expect(repo.reads, greaterThanOrEqualTo(1));
    });
  }
  testWidgets(
      'guest cannot select GROUP and no other beneficiaries can be selected',
      (t) async {
    await start(t, guest: true);
    await tap(t, find.text('Nhóm'));
    expect(find.text('Cần đăng nhập để chọn Nhóm'), findsOneWidget);
    await info(t, scope: 'PERSONAL');
    await tap(t, find.byKey(const Key('add-item')));
    expect(find.widgetWithText(CheckboxListTile, 'Bình'), findsNothing);
    expect(
        t
            .widget<CheckboxListTile>(
                find.widgetWithText(CheckboxListTile, 'An'))
            .onChanged,
        isNull);
  });
  testWidgets('AI suggestions are opt-in; manual category survives name edits',
      (t) async {
    await start(t, classifier: FoodClassifier(), suggester: SuggestAll());
    await info(t);
    await tap(t, find.byKey(const Key('add-item')));
    await t.enterText(find.byKey(const Key('item-name')), 'Pizza');
    await t.enterText(find.byKey(const Key('item-price')), '180000');
    await t.pump();
    expect(find.text('Ăn uống'), findsOneWidget);
    await tap(t, find.text('Ăn uống'));
    await tap(t, find.text('Đi chợ').last);
    await t.enterText(find.byKey(const Key('item-name')), 'Pizza mới');
    await t.pump();
    expect(find.text('Đi chợ'), findsOneWidget);
    await tap(t, find.text('Gợi ý người hưởng'));
    expect(
        t
            .widget<CheckboxListTile>(
                find.widgetWithText(CheckboxListTile, 'An'))
            .value,
        false);
    await tap(t, find.text('Dùng gợi ý'));
    expect(
        t
            .widget<CheckboxListTile>(
                find.widgetWithText(CheckboxListTile, 'An'))
            .value,
        true);
    expect(find.text('60.000 đ'), findsNWidgets(3));
  });
  testWidgets(
      'vault filters dates/group/person/payment and navigates to locked H01',
      (t) async {
    await start(t, location: '/bills');
    expect(find.text('Bữa tối nhà mình'), findsOneWidget);
    await tap(t, find.byTooltip('Bộ lọc'));
    await t.enterText(
        find.widgetWithText(TextField, 'Từ ngày'), '2026-11-07');
    await t.enterText(
        find.widgetWithText(TextField, 'Đến ngày'), '2026-11-07');
    await tap(t, find.text('Nhóm').last);
    await tap(t, find.text('Nhà chung').last);
    await tap(t, find.text('Người hưởng'));
    await tap(t, find.text('Bình').last);
    await tap(t, find.text('Thanh toán'));
    await tap(t, find.text('Chưa thanh toán').last);
    await tap(t, find.text('Áp dụng'));
    expect(find.text('Bữa tối nhà mình'), findsOneWidget);
    expect(find.text('Nháp đi chợ'), findsNothing);
    await tap(t, find.text('Bữa tối nhà mình'));
    expect(find.text('Đã xác nhận'), findsOneWidget);
    expect(find.text('Đã khóa chỉnh sửa tài chính'), findsNothing);
  });
  testWidgets('vault empty, loading, error and retry states', (t) async {
    final repo = MockBillRepository(state: MockBillState.empty);
    final container = await start(t, location: '/bills', repo: repo);
    expect(find.textContaining('Chưa có hóa đơn'), findsOneWidget);
    expect(find.text('Tạo hóa đơn'), findsOneWidget);
    repo.state = MockBillState.loading;
    container.invalidate(billListProvider);
    await t.pump();
    await t.pump(const Duration(milliseconds: 50));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    repo.completeLoading(nextState: MockBillState.error);
    await t.pumpAndSettle();
    expect(find.text('Không tải được hóa đơn'), findsOneWidget);
    repo.state = MockBillState.success;
    await tap(t, find.text('Thử lại'));
    expect(find.text('Bữa tối nhà mình'), findsOneWidget);
  });
  testWidgets(
      'edit draft loads existing values and preserves id/version on update',
      (t) async {
    final repo = MockBillRepository();
    final id = BillFixtures.h05.id;
    await start(t, repo: repo, location: '/bills/$id/edit');
    expect(find.text('Nháp đi chợ'), findsOneWidget);
    await t.enterText(find.byKey(const Key('bill-title')), 'Đi chợ mới');
    await tap(t, find.text('Lưu bản nháp'));
    final b = (await repo.getBillDetail(id)).data;
    expect(b.title, 'Đi chợ mới');
    expect(b.version, 2);
    expect(b.contentVersion, 1);
  });
  testWidgets(
      'unassigned item blocks confirm and switching PERSONAL assigns owner only',
      (t) async {
    final c = await start(t);
    await info(t);
    await addItem(t, 'Món chưa gán', 100000, '1', []);
    await tap(t, find.byKey(const Key('next-step')));
    expect(t.widget<FilledButton>(find.byKey(const Key('next-step'))).onPressed,
        isNull);
    final editor = c.read(billEditorProvider('new'));
    editor.setScope('PERSONAL');
    await t.pumpAndSettle();
    expect(editor.items.single.beneficiaryIds, [BillFixtures.an]);
    expect(editor.canConfirm, true);
  });
  testWidgets('invalid date range keeps filter open and does not submit query',
      (t) async {
    final c = await start(t, location: '/bills');
    await tap(t, find.byTooltip('Bộ lọc'));
    await t.enterText(
        find.widgetWithText(TextField, 'Từ ngày'), '2026-12-01');
    await t.enterText(
        find.widgetWithText(TextField, 'Đến ngày'), '2026-11-01');
    await tap(t, find.text('Áp dụng'));
    expect(find.textContaining('Kiểm tra khoảng ngày'), findsOneWidget);
    expect(c.read(billFilterProvider).fromDate, isNull);
  });
  testWidgets(
      'confirmed bill edit route is refused and cannot overwrite as a new bill',
      (t) async {
    await start(t, location: '/bills/${BillFixtures.h01.id}/edit');
    expect(find.text('Không mở được bản nháp'), findsOneWidget);
    expect(find.byKey(const Key('next-step')), findsNothing);
    expect(find.text('Tải lại bản nháp'), findsOneWidget);
  });
  testWidgets('render information screen at phone width without overflow',
      (t) async {
    final windir = Platform.environment['WINDIR'];
    if (windir != null) {
      final font = File('$windir/Fonts/arial.ttf');
      if (font.existsSync()) {
        await t.runAsync(() async {
          final loader = FontLoader('Roboto')
            ..addFont(
                Future.value(ByteData.sublistView(await font.readAsBytes())));
          await loader.load();
        });
      }
    }
    final flutterRoot = Platform.environment['FLUTTER_ROOT'];
    if (flutterRoot != null) {
      final icons = File(
          '$flutterRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
      if (icons.existsSync()) {
        await t.runAsync(() async {
          final loader = FontLoader('MaterialIcons')
            ..addFont(
                Future.value(ByteData.sublistView(await icons.readAsBytes())));
          await loader.load();
        });
      }
    }
    await start(t);
    expect(t.takeException(), isNull);
    await t.pumpWidget(RepaintBoundary(
        key: const Key('preview'),
        child: ProviderScope(overrides: [
          billRepositoryProvider.overrideWithValue(MockBillRepository()),
          billSessionProvider.overrideWithValue(const SessionState(
              mode: AppMode.authenticated,
              userId: BillFixtures.an,
              displayName: 'An')),
          billParticipantsProvider.overrideWithValue(participants),
          billGroupsProvider.overrideWithValue(groups),
          billRouterProvider.overrideWithValue(
              createBillRouter(initialLocation: '/bills/new'))
        ], child: const BillsApp())));
    await t.pumpAndSettle();
    await t.runAsync(() async {
      final boundary = t.renderObject<RenderRepaintBoundary>(
          find.byKey(const Key('preview')));
      final image = await boundary.toImage();
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      expect(bytes, isNotNull);
      if (_writeTestScreenshots) {
        final file = File('../../tmp/fe2-information.png');
        file.parent.createSync(recursive: true);
        file.writeAsBytesSync(bytes!.buffer.asUint8List());
      }
      image.dispose();
    });
    expect(t.takeException(), isNull);
  });
}
