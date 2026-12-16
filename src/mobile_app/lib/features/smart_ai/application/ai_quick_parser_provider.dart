import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../bills/application/bill_providers.dart';
import '../domain/quick_expense.dart';
import '../quick/vietnamese_quick_expense_parser.dart';

final quickExpenseParserProvider = Provider<QuickExpenseParser>(
  (ref) => VietnameseQuickExpenseParser(
    categoryClassifier: ref.watch(categoryClassifierProvider),
  ),
);

List<Override> aiQuickParserOverrides(QuickExpenseParser parser) => [
      quickExpenseParserProvider.overrideWithValue(parser),
    ];
