import 'dart:io';

import 'package:exma_mobile/features/smart_ai/application/ai_classifier_provider.dart';
import 'package:exma_mobile/features/smart_ai/application/ai_quick_parser_provider.dart';
import 'package:exma_mobile/features/smart_ai/category/keyword_category_classifier.dart';
import 'package:exma_mobile/features/smart_ai/domain/quick_expense.dart';
import 'package:exma_mobile/features/smart_ai/quick/vietnamese_quick_expense_parser.dart';
import 'package:exma_mobile/shared/enums.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const parser = VietnameseQuickExpenseParser();
  const defaultPeople = ['An', 'Bình', 'Chi', 'Mai', 'Huy', 'Trường'];
  const defaultGroups = ['Nhà chung', 'Team đi làm', 'Du lịch Đà Lạt'];

  group('1. Core AI12 examples & contract guarantees', () {
    test('01. "Bình mượn 200k" -> PAYER_LENDS_ALL, current user lends Binh',
        () {
      final res = parser.parse('Bình mượn 200k', knownPeople: defaultPeople);
      expect(res.totalAmountVnd, 200000);
      expect(res.payerIsCurrentUser, isTrue);
      expect(res.payerNameHint, isNull);
      expect(res.participantNameHints, ['Bình']);
      expect(res.includeCurrentUserInParticipants, isFalse);
      expect(res.splitHint, QuickExpenseSplitHint.payerLendsAll);
      expect(res.intent, QuickExpenseIntent.lendOrBorrow);
      expect(res.items, isEmpty);
      expect(res.confidence, greaterThanOrEqualTo(0.80));
      expect(res.isAmbiguous, isFalse);
    });

    test('02. "An trả lẩu 450k chia Bình Chi" -> EQUAL, payer An', () {
      final res = parser.parse(
        'An trả lẩu 450k chia Bình Chi',
        knownPeople: defaultPeople,
      );
      expect(res.title, 'Lẩu');
      expect(res.totalAmountVnd, 450000);
      expect(res.payerNameHint, 'An');
      expect(res.payerIsCurrentUser, isFalse);
      expect(res.participantNameHints, ['Bình', 'Chi']);
      expect(res.splitHint, QuickExpenseSplitHint.equal);
      expect(res.categoryCode, ItemCategory.foodDrink.jsonValue);
      expect(res.items.length, 1);
      expect(res.items.first.lineTotalVnd, 450000);
      expect(res.confidence, greaterThanOrEqualTo(0.85));
    });

    test('03. "Phở 120k chia đôi Mai" -> EQUAL, includes current user', () {
      final res =
          parser.parse('Phở 120k chia đôi Mai', knownPeople: defaultPeople);
      expect(res.title, 'Phở');
      expect(res.totalAmountVnd, 120000);
      expect(res.payerIsCurrentUser, isTrue);
      expect(res.payerNameHint, isNull);
      expect(res.participantNameHints, ['Mai']);
      expect(res.includeCurrentUserInParticipants, isTrue);
      expect(res.splitHint, QuickExpenseSplitHint.equal);
      expect(res.categoryCode, ItemCategory.foodDrink.jsonValue);
      expect(res.confidence, greaterThanOrEqualTo(0.85));
    });

    test('04. "Cafe 90k nhóm Nhà chung" -> EQUAL, group Nhà chung', () {
      final res = parser.parse(
        'Cafe 90k nhóm Nhà chung',
        knownPeople: defaultPeople,
        knownGroups: defaultGroups,
      );
      expect(res.title, 'Cafe');
      expect(res.totalAmountVnd, 90000);
      expect(res.groupNameHint, 'Nhà chung');
      expect(res.splitHint, QuickExpenseSplitHint.equal);
      expect(res.categoryCode, ItemCategory.foodDrink.jsonValue);
      expect(res.confidence, greaterThanOrEqualTo(0.85));
    });

    test('05. "Lẩu 480k chia Bình Chi" -> EQUAL, current user + Binh + Chi',
        () {
      final res =
          parser.parse('Lẩu 480k chia Bình Chi', knownPeople: defaultPeople);
      expect(res.title, 'Lẩu');
      expect(res.totalAmountVnd, 480000);
      expect(res.payerIsCurrentUser, isTrue);
      expect(res.participantNameHints, ['Bình', 'Chi']);
      expect(res.includeCurrentUserInParticipants, isTrue);
      expect(res.splitHint, QuickExpenseSplitHint.equal);
      expect(res.categoryCode, ItemCategory.foodDrink.jsonValue);
    });

    test('06. Accentless equivalents of core examples parse identically', () {
      final r1 = parser.parse('binh muon 200k', knownPeople: defaultPeople);
      expect(r1.totalAmountVnd, 200000);
      expect(r1.participantNameHints, ['Bình']);
      expect(r1.splitHint, QuickExpenseSplitHint.payerLendsAll);

      final r2 = parser.parse(
        'an tra lau 450k chia binh chi',
        knownPeople: defaultPeople,
      );
      expect(r2.totalAmountVnd, 450000);
      expect(r2.payerNameHint, 'An');
      expect(r2.participantNameHints, ['Bình', 'Chi']);
      expect(r2.splitHint, QuickExpenseSplitHint.equal);

      final r3 = parser.parse(
        'cafe 90k nhom nha chung',
        knownGroups: defaultGroups,
      );
      expect(r3.totalAmountVnd, 90000);
      expect(r3.groupNameHint, 'Nhà chung');
      expect(r3.splitHint, QuickExpenseSplitHint.equal);
    });
  });

  group('2. Vietnamese money formats & abbreviations', () {
    test('07. Uppercase and spaced "k" ("120K", "120 k")', () {
      expect(parser.parse('Phở 120K').totalAmountVnd, 120000);
      expect(parser.parse('Phở 120 k').totalAmountVnd, 120000);
    });

    test('08. Decimal triệu with dot and comma ("1.5tr", "1,5 tr")', () {
      expect(parser.parse('Tiền nhà 1.5tr').totalAmountVnd, 1500000);
      expect(parser.parse('Tiền nhà 1,5 tr').totalAmountVnd, 1500000);
    });

    test('09. Compact shorthand ("1tr5", "1tr25", "120k5")', () {
      expect(parser.parse('Tiền phòng 1tr5').totalAmountVnd, 1500000);
      expect(parser.parse('Tiền phòng 1tr25').totalAmountVnd, 1250000);
      expect(parser.parse('Bún bò 120k5').totalAmountVnd, 120500);
    });

    test('10. Colloquial "củ", "rưỡi", "nghìn", "ngàn"', () {
      expect(parser.parse('Tiền nhà 1 củ').totalAmountVnd, 1000000);
      expect(parser.parse('Tiền nhà 1 củ 5').totalAmountVnd, 1500000);
      expect(parser.parse('Tiền nhà 1 triệu rưỡi').totalAmountVnd, 1500000);
      expect(parser.parse('Đổ xăng 200 nghìn').totalAmountVnd, 200000);
      expect(parser.parse('Đổ xăng 200 ngàn').totalAmountVnd, 200000);
    });

    test('11. Thousands separators & currency suffixes ("50.000", "1.500.000đ", "50000 vnd", "50000₫")',
        () {
      expect(parser.parse('Cơm tấm 50.000').totalAmountVnd, 50000);
      expect(parser.parse('Cơm tấm 50,000').totalAmountVnd, 50000);
      expect(parser.parse('Vé máy bay 1.500.000đ').totalAmountVnd, 1500000);
      expect(parser.parse('Cơm tấm 50000 vnd').totalAmountVnd, 50000);
      expect(parser.parse('Cơm tấm 50000₫').totalAmountVnd, 50000);
      expect(parser.parse('Cơm tấm 50.000 đ').totalAmountVnd, 50000);
    });

    test('12. Decimal k & thousands-grouped k ("12.5k", "1.500k")', () {
      expect(parser.parse('Gửi xe 12.5k').totalAmountVnd, 12500);
      expect(parser.parse('Đặt bàn 1.500k').totalAmountVnd, 1500000);
    });

    test('13. Explicit multipliers ("35k x2", "35k * 3", "2 x 35k", "x2 35k")',
        () {
      final r1 = parser.parse('Cà phê 35k x2');
      expect(r1.totalAmountVnd, 70000);
      expect(r1.items.single.quantity, 2);
      expect(r1.items.single.unitPriceVnd, 35000);
      expect(r1.items.single.lineTotalVnd, 70000);

      final r2 = parser.parse('Cà phê 35k * 3');
      expect(r2.totalAmountVnd, 105000);
      expect(r2.items.single.quantity, 3);

      final r3 = parser.parse('2 x 35k cà phê');
      expect(r3.totalAmountVnd, 70000);
      expect(r3.items.single.quantity, 2);

      final r4 = parser.parse('x2 35k cà phê');
      expect(r4.totalAmountVnd, 70000);
    });

    test('14. Per-unit pricing ("2 ly trà sữa 35k/ly")', () {
      final res = parser.parse('2 ly trà sữa 35k/ly');
      expect(res.totalAmountVnd, 70000);
      expect(res.title, 'Trà sữa');
      expect(res.items.single.quantity, 2);
      expect(res.items.single.unitPriceVnd, 35000);
      expect(res.items.single.lineTotalVnd, 70000);
      expect(res.categoryCode, ItemCategory.foodDrink.jsonValue);
    });

    test('15. Ambiguous leading count WITHOUT "/ly" ("2 ly trà sữa 70k") is NOT multiplied',
        () {
      final res = parser.parse('2 ly trà sữa 70k');
      expect(res.totalAmountVnd, 70000);
      expect(res.items.single.quantity, 1);
    });

    test('16. Additive multi-item ("Phở 60k + Trà đá 10k chia Bình", "Bún bò 50k, cà phê 30k")',
        () {
      final r1 = parser.parse(
        'Phở 60k + Trà đá 10k chia Bình',
        knownPeople: defaultPeople,
      );
      expect(r1.totalAmountVnd, 70000);
      expect(r1.items.length, 2);
      expect(r1.items[0].name, 'Phở');
      expect(r1.items[0].lineTotalVnd, 60000);
      expect(r1.items[1].name, 'Trà đá');
      expect(r1.items[1].lineTotalVnd, 10000);
      expect(r1.participantNameHints, ['Bình']);
      expect(r1.splitHint, QuickExpenseSplitHint.equal);

      final r2 = parser.parse('Bún bò 50k, cà phê 30k');
      expect(r2.totalAmountVnd, 80000);
      expect(r2.items.length, 2);
    });
  });

  group('3. Unicode NFC / NFD & casing normalization', () {
    test('17. NFD decomposed Vietnamese input matches NFC knownPeople', () {
      const realNfd = 'Bi\u0300nh m\u01B0\u01A1\u0323n 200k';
      final res = parser.parse(realNfd, knownPeople: defaultPeople);
      expect(res.totalAmountVnd, 200000);
      expect(res.participantNameHints, ['Bình']);
      expect(res.splitHint, QuickExpenseSplitHint.payerLendsAll);
    });

    test('18. NFD food & split phrase ("Pho\u031B\u0309 120k chia \u0111o\u0302i Mai")',
        () {
      const nfd = 'Pho\u031B\u0309 120k chia \u0111o\u0302i Mai';
      final res = parser.parse(nfd, knownPeople: defaultPeople);
      expect(res.totalAmountVnd, 120000);
      expect(res.participantNameHints, ['Mai']);
      expect(res.splitHint, QuickExpenseSplitHint.equal);
      expect(res.categoryCode, ItemCategory.foodDrink.jsonValue);
    });

    test('19. ALL CAPS Vietnamese input parses accurately', () {
      final res = parser.parse(
        'AN TRẢ LẨU 450K CHIA BÌNH CHI',
        knownPeople: defaultPeople,
      );
      expect(res.totalAmountVnd, 450000);
      expect(res.payerNameHint, 'An');
      expect(res.participantNameHints, ['Bình', 'Chi']);
      expect(res.splitHint, QuickExpenseSplitHint.equal);
    });

    test('20. Whitespace, punctuation, and "3d" non-currency guard', () {
      final res = parser.parse('  Vé xem phim 3d   180k !! ');
      expect(res.totalAmountVnd, 180000);
      expect(res.categoryCode, ItemCategory.entertainment.jsonValue);
    });
  });

  group('4. Intent, payer, participants, group & splitHint', () {
    test('21. Reverse borrow: "mượn Bình 200k" -> payer Bình, borrower self',
        () {
      final res = parser.parse('mượn Bình 200k', knownPeople: defaultPeople);
      expect(res.totalAmountVnd, 200000);
      expect(res.payerNameHint, 'Bình');
      expect(res.payerIsCurrentUser, isFalse);
      expect(res.participantNameHints, isEmpty);
      expect(res.includeCurrentUserInParticipants, isTrue);
      expect(res.splitHint, QuickExpenseSplitHint.payerLendsAll);
    });

    test('22. "Bình trả hộ 200k" -> payer Bình, borrower self', () {
      final res = parser.parse('Bình trả hộ 200k', knownPeople: defaultPeople);
      expect(res.totalAmountVnd, 200000);
      expect(res.payerNameHint, 'Bình');
      expect(res.payerIsCurrentUser, isFalse);
      expect(res.includeCurrentUserInParticipants, isTrue);
      expect(res.splitHint, QuickExpenseSplitHint.payerLendsAll);
    });

    test('23. Third-party lend/pay-for: "An trả hộ Bình 200k" & "Bình mượn An 200k"',
        () {
      final r1 =
          parser.parse('An trả hộ Bình 200k', knownPeople: defaultPeople);
      expect(r1.totalAmountVnd, 200000);
      expect(r1.payerNameHint, 'An');
      expect(r1.payerIsCurrentUser, isFalse);
      expect(r1.participantNameHints, ['Bình']);
      expect(r1.splitHint, QuickExpenseSplitHint.payerLendsAll);

      final r2 = parser.parse('Bình mượn An 200k', knownPeople: defaultPeople);
      expect(r2.totalAmountVnd, 200000);
      expect(r2.payerNameHint, 'An');
      expect(r2.participantNameHints, ['Bình']);
      expect(r2.splitHint, QuickExpenseSplitHint.payerLendsAll);
    });

    test('24. Self-payer explicit pronoun ("Mình trả lẩu 450k chia Bình Chi")',
        () {
      final res = parser.parse(
        'Mình trả lẩu 450k chia Bình Chi',
        knownPeople: defaultPeople,
      );
      expect(res.totalAmountVnd, 450000);
      expect(res.payerIsCurrentUser, isTrue);
      expect(res.payerNameHint, isNull);
      expect(res.participantNameHints, ['Bình', 'Chi']);
      expect(res.includeCurrentUserInParticipants, isTrue);
      expect(res.splitHint, QuickExpenseSplitHint.equal);
    });

    test('25. Group with payer ("An trả cafe 90k nhóm Nhà chung")', () {
      final res = parser.parse(
        'An trả cafe 90k nhóm Nhà chung',
        knownPeople: defaultPeople,
        knownGroups: defaultGroups,
      );
      expect(res.totalAmountVnd, 90000);
      expect(res.payerNameHint, 'An');
      expect(res.payerIsCurrentUser, isFalse);
      expect(res.groupNameHint, 'Nhà chung');
      expect(res.splitHint, QuickExpenseSplitHint.equal);
    });

    test('26. Exact known group matched without explicit "nhóm" cue', () {
      final res = parser.parse(
        'Ăn tối 300k Du lịch Đà Lạt',
        knownGroups: defaultGroups,
      );
      expect(res.totalAmountVnd, 300000);
      expect(res.groupNameHint, 'Du lịch Đà Lạt');
      expect(res.splitHint, QuickExpenseSplitHint.equal);
    });

    test('27. Custom split with ratio ("Lẩu 400k chia tỷ lệ 60/40 Bình")', () {
      final res = parser.parse(
        'Lẩu 400k chia tỷ lệ 60/40 Bình',
        knownPeople: defaultPeople,
      );
      expect(res.totalAmountVnd, 400000);
      expect(res.splitHint, QuickExpenseSplitHint.custom);
      expect(res.intent, QuickExpenseIntent.customSplit);
      expect(res.participantNameHints, ['Bình']);
    });

    test('28. Custom split with percentage ("Ăn trưa 300k chia 70% 30% Bình Chi")',
        () {
      final res = parser.parse(
        'Ăn trưa 300k chia 70% 30% Bình Chi',
        knownPeople: defaultPeople,
      );
      expect(res.totalAmountVnd, 300000);
      expect(res.splitHint, QuickExpenseSplitHint.custom);
      expect(res.participantNameHints, ['Bình', 'Chi']);
    });

    test('29. Custom split with per-person amounts ("Lẩu 400k Bình 150k Chi 250k")',
        () {
      final res = parser.parse(
        'Lẩu 400k Bình 150k Chi 250k',
        knownPeople: defaultPeople,
      );
      expect(res.totalAmountVnd, 400000);
      expect(res.title, 'Lẩu');
      expect(res.splitHint, QuickExpenseSplitHint.custom);
      expect(res.participantNameHints, ['Bình', 'Chi']);
      expect(res.items.length, 2);
      expect(res.items[0].lineTotalVnd, 150000);
      expect(res.items[1].lineTotalVnd, 250000);
    });

    test('30. Custom split phrase ("Tiền nhà 3tr chia không đều Bình Chi")', () {
      final res = parser.parse(
        'Tiền nhà 3tr chia không đều Bình Chi',
        knownPeople: defaultPeople,
      );
      expect(res.totalAmountVnd, 3000000);
      expect(res.splitHint, QuickExpenseSplitHint.custom);
      expect(res.categoryCode, ItemCategory.utilities.jsonValue);
      expect(res.participantNameHints, ['Bình', 'Chi']);
    });

    test('31. Personal expenses ("Phở 50k", "Đổ xăng 100k") have splitHint == null',
        () {
      final r1 = parser.parse('Phở 50k', knownPeople: defaultPeople);
      expect(r1.totalAmountVnd, 50000);
      expect(r1.splitHint, isNull);
      expect(r1.intent, QuickExpenseIntent.personalExpense);
      expect(r1.payerIsCurrentUser, isTrue);
      expect(r1.participantNameHints, isEmpty);

      final r2 = parser.parse('Đổ xăng 100k', knownPeople: defaultPeople);
      expect(r2.totalAmountVnd, 100000);
      expect(r2.splitHint, isNull);
      expect(r2.categoryCode, ItemCategory.transport.jsonValue);
    });

    test('32. Grammatical person fallback when knownPeople is empty', () {
      final res = parser.parse('An trả lẩu 450k chia Bình Chi');
      expect(res.payerNameHint, 'An');
      expect(res.participantNameHints, ['Bình', 'Chi']);
      expect(res.splitHint, QuickExpenseSplitHint.equal);
    });
  });

  group('5. Known people / groups matching & collision guards', () {
    test('33. Unique full name matched by given name ("Nguyễn Văn Bình")', () {
      final res = parser.parse(
        'Bình mượn 200k',
        knownPeople: ['Nguyễn Văn Bình', 'Trần Thị Mai'],
      );
      expect(res.participantNameHints, ['Nguyễn Văn Bình']);
      expect(res.isAmbiguous, isFalse);
    });

    test('34. Duplicate given-name collision flags AMBIGUOUS_PERSON_MATCH', () {
      final res = parser.parse(
        'Bình mượn 200k',
        knownPeople: ['Nguyễn Văn Bình', 'Trần Đức Bình'],
      );
      expect(res.totalAmountVnd, 200000);
      expect(res.participantNameHints, isEmpty);
      expect(res.ambiguityReasons,
          contains(QuickExpenseAmbiguity.ambiguousPersonMatch));
      expect(res.confidence, lessThanOrEqualTo(0.55));
    });

    test('35. Middle + given name disambiguates duplicate given names', () {
      final res = parser.parse(
        'Đức Bình mượn 200k',
        knownPeople: ['Nguyễn Văn Bình', 'Trần Đức Bình'],
      );
      expect(res.participantNameHints, ['Trần Đức Bình']);
      expect(res.ambiguityReasons,
          isNot(contains(QuickExpenseAmbiguity.ambiguousPersonMatch)));
    });

    test('36. Duplicate identical entry in knownPeople does NOT cause false ambiguity',
        () {
      final res = parser.parse(
        'Bình mượn 200k',
        knownPeople: ['Bình', 'Bình'],
      );
      expect(res.participantNameHints, ['Bình']);
      expect(res.isAmbiguous, isFalse);
    });

    test('37. Diacritic & context guard prevents false matches for An/Chi/Bình/Trà',
        () {
      const trickyPeople = ['An', 'Chi', 'Bình', 'Trà'];

      final r1 = parser.parse('Ăn phở 120k', knownPeople: trickyPeople);
      expect(r1.payerNameHint, isNull);
      expect(r1.participantNameHints, isEmpty);
      expect(r1.splitHint, isNull);

      final r2 =
          parser.parse('Chị mua bình gas 350k', knownPeople: trickyPeople);
      expect(r2.totalAmountVnd, 350000);
      expect(r2.participantNameHints, isEmpty);
      expect(r2.payerNameHint, isNull);
      expect(r2.categoryCode, ItemCategory.utilities.jsonValue);

      final r3 = parser.parse('Trà sữa 45k', knownPeople: trickyPeople);
      expect(r3.totalAmountVnd, 45000);
      expect(r3.participantNameHints, isEmpty);
      expect(r3.splitHint, isNull);

      final r4 = parser.parse('an pho 120k', knownPeople: trickyPeople);
      expect(r4.totalAmountVnd, 120000);
      expect(r4.payerNameHint, isNull);
      expect(r4.participantNameHints, isEmpty);
    });

    test('38. Ambiguous group prefix flags AMBIGUOUS_GROUP_MATCH', () {
      final res = parser.parse(
        'Cafe 90k nhóm Nhà chung',
        knownGroups: ['Nhà chung Q1', 'Nhà chung Q7'],
      );
      expect(res.totalAmountVnd, 90000);
      expect(res.groupNameHint, isNull);
      expect(res.ambiguityReasons,
          contains(QuickExpenseAmbiguity.ambiguousGroupMatch));
      expect(res.confidence, lessThanOrEqualTo(0.55));
    });
  });

  group('6. Ambiguous, invalid & boundary inputs', () {
    test('39. Empty, whitespace, punctuation, and emoji-only inputs', () {
      for (final raw in ['', '   ', '???', '🍜💸']) {
        final res = parser.parse(raw);
        expect(res.totalAmountVnd, isNull);
        expect(res.splitHint, isNull);
        expect(res.confidence, 0.0);
        expect(res.ambiguityReasons, contains(QuickExpenseAmbiguity.emptyInput));
      }
    });

    test('40. Missing amount ("Đi ăn lẩu với Bình")', () {
      final res =
          parser.parse('Đi ăn lẩu với Bình', knownPeople: defaultPeople);
      expect(res.totalAmountVnd, isNull);
      expect(res.ambiguityReasons, contains(QuickExpenseAmbiguity.missingAmount));
      expect(res.confidence, lessThanOrEqualTo(0.45));
    });

    test('41. Negative, zero, sub-VND fraction, and zero multiplier rejected',
        () {
      for (final raw in [
        'Phở -50k',
        'Bình mượn 0k',
        'Cà phê 35k x0',
        'Phở 1.2345k',
      ]) {
        final res = parser.parse(raw, knownPeople: defaultPeople);
        expect(res.totalAmountVnd, isNull, reason: 'Failed for "$raw"');
        expect(res.ambiguityReasons, contains(QuickExpenseAmbiguity.invalidAmount),
            reason: 'Failed for "$raw"');
        expect(res.confidence, lessThanOrEqualTo(0.35));
      }
    });

    test('42. Overflow VND boundary flags AMOUNT_OUT_OF_RANGE', () {
      final res = parser.parse('Phở 999999999999999999k');
      expect(res.totalAmountVnd, isNull);
      expect(res.ambiguityReasons,
          contains(QuickExpenseAmbiguity.amountOutOfRange));
      expect(res.confidence, lessThanOrEqualTo(0.35));
    });

    test('43. Conflicting amounts never fabricated ("Phở 120k 150k", mismatched shares)',
        () {
      final r1 = parser.parse('Phở 120k 150k');
      expect(r1.totalAmountVnd, isNull);
      expect(r1.items, isEmpty);
      expect(r1.ambiguityReasons,
          contains(QuickExpenseAmbiguity.conflictingAmounts));
      expect(r1.confidence, lessThanOrEqualTo(0.35));

      final r2 = parser.parse(
        'Lẩu 400k Bình 100k Chi 100k',
        knownPeople: defaultPeople,
      );
      expect(r2.totalAmountVnd, isNull);
      expect(r2.ambiguityReasons,
          contains(QuickExpenseAmbiguity.conflictingAmounts));
      expect(r2.confidence, lessThanOrEqualTo(0.35));
    });

    test('44. Person + amount without verb ("Bình 200k", "An Bình 200k") is ambiguous',
        () {
      for (final raw in ['Bình 200k', 'An Bình 200k']) {
        final res = parser.parse(raw, knownPeople: defaultPeople);
        expect(res.totalAmountVnd, 200000);
        expect(res.payerNameHint, isNull);
        expect(res.participantNameHints, isEmpty);
        expect(res.splitHint, isNull);
        expect(res.intent, QuickExpenseIntent.ambiguous);
        expect(res.ambiguityReasons,
            contains(QuickExpenseAmbiguity.ambiguousIntent));
        expect(res.confidence, lessThanOrEqualTo(0.45));
      }
    });

    test('45. Dates, times, and phone numbers are never parsed as money', () {
      expect(parser.parse('15/12/2026').totalAmountVnd, isNull);
      expect(parser.parse('0912345678').totalAmountVnd, isNull);
      expect(parser.parse('18:30').totalAmountVnd, isNull);

      final withDate = parser.parse('Ăn trưa 15/12 18:30 120k');
      expect(withDate.totalAmountVnd, 120000);
    });

    test('46. Very long noisy input finishes safely under 5 ms', () {
      final noisy = 'Ăn lẩu 450k chia Bình Chi ${'ghi chú thêm ' * 60}';
      final sw = Stopwatch()..start();
      final res = parser.parse(noisy, knownPeople: defaultPeople);
      sw.stop();
      expect(res.totalAmountVnd, 450000);
      expect(sw.elapsedMicroseconds / 1000.0, lessThan(5.0));
    });
  });

  group('7. Category classification & Riverpod provider integration', () {
    test('47. Built-in classifier maps all HD01 Vietnamese categories', () {
      expect(parser.parse('Phở 50k').categoryCode,
          ItemCategory.foodDrink.jsonValue);
      expect(parser.parse('Grab 45k').categoryCode,
          ItemCategory.transport.jsonValue);
      expect(parser.parse('Tiền điện 500k').categoryCode,
          ItemCategory.utilities.jsonValue);
      expect(parser.parse('Đi chợ 200k').categoryCode,
          ItemCategory.groceries.jsonValue);
      expect(parser.parse('Nhà thuốc 150k').categoryCode,
          ItemCategory.health.jsonValue);
      expect(parser.parse('Karaoke 600k chia Bình').categoryCode,
          ItemCategory.entertainment.jsonValue);
      expect(parser.parse('Áo khoác 400k').categoryCode,
          ItemCategory.shopping.jsonValue);
      expect(parser.parse('Khách sạn 1.2tr').categoryCode,
          ItemCategory.travel.jsonValue);
      expect(parser.parse('Khoản abc 100k').categoryCode,
          ItemCategory.uncategorized.jsonValue);
    });

    test('48. Integrates with KeywordCategoryClassifier & Riverpod provider',
        () {
      final jsonStr =
          File('assets/config/category_keywords.json').readAsStringSync();
      final classifier = KeywordCategoryClassifier.fromJson(jsonStr);

      final container = ProviderContainer(
        overrides: aiCategoryOverrides(classifier),
      );
      addTearDown(container.dispose);

      final providedParser = container.read(quickExpenseParserProvider);
      final res = providedParser.parse(
        'Sữa tươi 120k chia đôi Mai',
        knownPeople: defaultPeople,
      );
      expect(res.totalAmountVnd, 120000);
      expect(res.categoryCode, ItemCategory.groceries.jsonValue);
      expect(res.participantNameHints, ['Mai']);
      expect(res.splitHint, QuickExpenseSplitHint.equal);
    });
  });

  group('Semantic review', () {
    QuickExpenseParseResult parse(String input) => parser.parse(input,
        knownPeople: defaultPeople, knownGroups: defaultGroups);

    for (final suffix in ['', ' nhóm Nhà chung']) {
      test('custom shares retain payer and group$suffix', () {
        final r = parse('An trả lẩu 400k Bình 150k Chi 250k$suffix');
        expect(r.payerNameHint, 'An');
        expect(r.payerIsCurrentUser, isFalse);
        expect(r.groupNameHint, suffix.isEmpty ? isNull : 'Nhà chung');
        expect(r.title, 'Lẩu');
        expect(r.participantNameHints, ['Bình', 'Chi']);
        expect(r.totalAmountVnd, 400000);
        expect(r.hasSufficientFinancialData, isTrue);
      });
    }

    for (final input in [
      'Bình không nợ tôi 200k',
      'Binh khong muon 200k',
      'Bình trả nợ 200k',
      'Bình đã trả tôi 200k',
      'Bình đã trả nợ 200k',
      'Bình trả lại 200k',
      'Bình chuyển khoản 200k',
      'Hoàn tiền 200k',
      'Bình chưa vay 200k',
      'Bình nợ 200k đã trả',
      'Bình không trả hộ 200k',
      'Bình muốn mua phở 50k',
      'Bình không còn nợ tôi 200k',
      'Bình trả nốt nợ 200k',
      'Bình trả tôi 200k',
      'Bình nợ 200k trả rồi',
      'Bình trả 200k tiền nợ',
      'Bình không có nợ tôi 200k',
    ]) {
      test('unsupported intent: $input', () {
        final r = parse(input);
        expect(r.intent, QuickExpenseIntent.ambiguous);
        expect(r.splitHint, isNull);
        expect(r.payerIsCurrentUser, isFalse);
        expect(r.ambiguityReasons,
            contains(QuickExpenseAmbiguity.ambiguousIntent));
        expect(r.confidence, lessThanOrEqualTo(0.45));
        expect(r.hasSufficientFinancialData, isFalse);
      });
    }

    for (final input in [
      'Lẩu 400k chia đôi Bình Chi',
      'Lẩu 400k chia ba Bình',
      'Lẩu 400k chia 2 người Bình Chi',
      'Lẩu 400k chia đôi'
    ]) {
      test('participant mismatch: $input', () {
        final r = parse(input);
        expect(r.totalAmountVnd, 400000);
        expect(r.ambiguityReasons,
            contains(QuickExpenseAmbiguity.participantCountMismatch));
        expect(r.splitHint, isNull);
        expect(r.confidence, lessThanOrEqualTo(0.45));
        expect(r.hasSufficientFinancialData, isFalse);
      });
    }
    test('three-way split includes implicit self once', () {
      final r = parse('Lẩu 400k chia ba Bình Chi');
      expect(r.title, 'Lẩu');
      expect(r.splitHint, QuickExpenseSplitHint.equal);
      expect(r.hasSufficientFinancialData, isTrue);
      expect(r.participantNameHints, ['Bình', 'Chi']);
    });
    test('truncated text must be reviewed', () {
      final r = parse('Phở 50k ${'a' * 500} + Trà 10k');
      expect(
          r.ambiguityReasons, contains(QuickExpenseAmbiguity.inputTruncated));
      expect(r.hasSufficientFinancialData, isFalse);
      expect(r.confidence, lessThanOrEqualTo(0.45));
      expect(parse('Phở 50k ${'a' * 492}').isAmbiguous, isFalse);
    });

    for (final input in [
      'Phở 50k + Trà đá -10k',
      'Phở 50k + Trà 0k',
      'Phở 50k + Trà 1.2345k',
      'Phở 50k + Trà 999999999999999999k',
      'Phở 12..5k',
      'Phở 1.2.3tr',
      'Phở 12.34.000đ',
      'Phở 50k + Trà 10kk',
      'Phở 50k + Trà −10k',
      'Phở 50k + Trà 10kabc',
      'Phở 50k + Trà 1,000.000đ',
      'Phở 50k-10k',
      'Phở 50k + Trà 12.34đ',
      'Lẩu 400k Bình 150k Chi 250k + nước -10k'
    ]) {
      test('unsafe money: $input', () {
        final r = parse(input);
        expect(r.totalAmountVnd, isNull);
        expect(r.items, isEmpty);
        expect(r.isAmbiguous, isTrue);
        expect(r.hasSufficientFinancialData, isFalse);
        expect(r.confidence, lessThanOrEqualTo(0.35));
      });
    }
    test('a tea name is not repayment', () {
      final r = parse('Trà lài 30k');
      expect(r.totalAmountVnd, 30000);
      expect(r.intent, QuickExpenseIntent.personalExpense);
      expect(r.hasSufficientFinancialData, isTrue);
    });
    test('spaced ratios and percentages are not participant counts', () {
      for (final ratio in ['60 / 40', '60 % 40 %']) {
        final r = parse('Lẩu 400k chia $ratio Bình Chi');
        expect(r.splitHint, QuickExpenseSplitHint.custom, reason: ratio);
        expect(r.ambiguityReasons,
            isNot(contains(QuickExpenseAmbiguity.participantCountMismatch)));
      }
    });
    test('editing the same roster refreshes participant and group hints', () {
      final people = ['Nguyễn Bình'];
      final groups = ['Nhà chung'];
      QuickExpenseParseResult read(String input) => parser.parse(input,
          knownPeople: people, knownGroups: groups);
      expect(read('Lẩu 400k chia Bình').participantNameHints, ['Nguyễn Bình']);
      expect(read('Cafe 90k nhóm Nhà').groupNameHint, 'Nhà chung');
      people[0] = 'Lê Bình';
      groups[0] = 'Nhà trọ';
      expect(read('Lẩu 400k chia Bình').participantNameHints, ['Lê Bình']);
      expect(read('Cafe 90k nhóm Nhà').groupNameHint, 'Nhà trọ');
    });
    test('a known Nam is a participant, not a count of five', () {
      final r =
          parser.parse('Lẩu 400k chia Nam Bình', knownPeople: ['Nam', 'Bình']);
      expect(r.participantNameHints, ['Nam', 'Bình']);
      expect(r.splitHint, QuickExpenseSplitHint.equal);
    });
    test('a bare debt verb needs a counterparty', () {
      final r = parse('Mượn 200k');
      expect(r.isAmbiguous, isTrue);
      expect(r.hasSufficientFinancialData, isFalse);
    });
    test('new debt with explicit creditor remains supported', () {
      final r = parse('Bình nợ tôi 200k');
      expect(r.intent, QuickExpenseIntent.lendOrBorrow);
      expect(r.payerIsCurrentUser, isTrue);
      expect(r.participantNameHints, ['Bình']);
      expect(r.hasSufficientFinancialData, isTrue);
    });
    test('explicit paid shares still preserve a current-user payer', () {
      final r = parse('Mình trả lẩu 400k Bình 150k Chi 250k nhóm Nhà chung');
      expect(r.payerIsCurrentUser, isTrue);
      expect(r.payerNameHint, isNull);
      expect(r.groupNameHint, 'Nhà chung');
      expect(r.isAmbiguous, isFalse);
    });
    test('positive amount alone cannot bypass review', () {
      final r = parse('Bình 200k');
      expect(r.isAmbiguous, isTrue);
      expect(r.hasSufficientFinancialData, isFalse);
    });
  });

  group('8. Latency benchmark (DoD < 5 ms)', () {
    test('49. Cold & warm parse latency across 20 diverse inputs is < 5 ms',
        () {
      final manyPeople = [
        for (var i = 1; i <= 20; i++) 'Thành viên $i',
        ...defaultPeople,
      ];
      final manyGroups = [
        for (var i = 1; i <= 10; i++) 'Nhóm số $i',
        ...defaultGroups,
      ];
      const samples = [
        'Bình mượn 200k',
        'An trả lẩu 450k chia Bình Chi',
        'Phở 120k chia đôi Mai',
        'Cafe 90k nhóm Nhà chung',
        'Lẩu 480k chia Bình Chi',
        'binh muon 200k',
        'an tra lau 450k chia binh chi',
        'pho 120k chia doi mai',
        'cafe 90k nhom nha chung',
        'Tiền nhà 1.5tr chia Bình Chi',
        'Cà phê 35k x2',
        '2 ly trà sữa 35k/ly',
        'Phở 60k + Trà đá 10k chia Bình',
        'Lẩu 400k Bình 150k Chi 250k',
        'Ăn trưa 300k chia 70% 30% Bình Chi',
        'Vé máy bay 1.500.000đ',
        'Grab 15/12 18:30 65k',
        'Bình 200k',
        'Đi ăn lẩu với Bình',
        'Khoản chi dài với nhiều từ mô tả đi siêu thị mua đồ dùng sinh hoạt 250k chia đôi Mai',
      ];

      // Measure cold first parse on a fresh parser instance.
      const coldParser = VietnameseQuickExpenseParser();
      final coldSw = Stopwatch()..start();
      coldParser.parse(
        samples.first,
        knownPeople: manyPeople,
        knownGroups: manyGroups,
      );
      coldSw.stop();
      final coldMs = coldSw.elapsedMicroseconds / 1000.0;

      // Warm up JIT.
      for (var w = 0; w < 5; w++) {
        for (final s in samples) {
          parser.parse(s, knownPeople: manyPeople, knownGroups: manyGroups);
        }
      }

      const iterations = 50;
      final latenciesUs = <int>[];
      for (var iter = 0; iter < iterations; iter++) {
        for (final s in samples) {
          final sw = Stopwatch()..start();
          parser.parse(s, knownPeople: manyPeople, knownGroups: manyGroups);
          sw.stop();
          latenciesUs.add(sw.elapsedMicroseconds);
        }
      }

      latenciesUs.sort();
      final count = latenciesUs.length;
      final meanMs =
          latenciesUs.reduce((a, b) => a + b) / count / 1000.0;
      final p50Ms = latenciesUs[(count * 0.50).floor()] / 1000.0;
      final p95Ms = latenciesUs[(count * 0.95).floor()] / 1000.0;
      final p99Ms = latenciesUs[(count * 0.99).floor()] / 1000.0;
      final maxMs = latenciesUs.last / 1000.0;

      // ignore: avoid_print
      print(
        'AI12_BENCHMARK n=$count cold_ms=${coldMs.toStringAsFixed(3)} '
        'mean_ms=${meanMs.toStringAsFixed(3)} '
        'p50_ms=${p50Ms.toStringAsFixed(3)} '
        'p95_ms=${p95Ms.toStringAsFixed(3)} '
        'p99_ms=${p99Ms.toStringAsFixed(3)} '
        'max_ms=${maxMs.toStringAsFixed(3)}',
      );

      expect(coldMs, lessThan(5.0));
      expect(p95Ms, lessThan(5.0));
      expect(maxMs, lessThan(5.0));
    });
  });
}
