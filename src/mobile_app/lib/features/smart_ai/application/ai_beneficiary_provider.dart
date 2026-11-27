import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../bills/application/bill_providers.dart';
import '../beneficiaries/history_beneficiary_suggester.dart';

List<Override> aiBeneficiaryOverrides(BeneficiaryHistorySource source) => [
      beneficiarySuggesterProvider.overrideWithValue(
        HistoryBeneficiarySuggester(source),
      ),
    ];
