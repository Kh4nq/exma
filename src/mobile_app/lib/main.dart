import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app/bills_app.dart';
import 'features/bills/application/bill_providers.dart';
import 'features/bills/data/bill_fixtures.dart';
import 'features/bills/data/mock_bill_repository.dart';

/// Explicit demo composition root. DP replaces these overrides with real sessions/repos.
void main() => runApp(ProviderScope(overrides: [
      billRepositoryProvider.overrideWithValue(MockBillRepository()),
      demoModeProvider.overrideWithValue(true),
      billSessionProvider.overrideWithValue(const SessionState(
          mode: AppMode.authenticated,
          userId: BillFixtures.an,
          displayName: 'An')),
      billParticipantsProvider.overrideWithValue(const [
        BillParticipant(BillFixtures.an, 'An'),
        BillParticipant(BillFixtures.binh, 'Bình'),
        BillParticipant(BillFixtures.chi, 'Chi')
      ]),
      billGroupsProvider.overrideWithValue(const [
        BillGroup(BillFixtures.groupId, 'Nhà chung', [
          BillParticipant(BillFixtures.an, 'An'),
          BillParticipant(BillFixtures.binh, 'Bình'),
          BillParticipant(BillFixtures.chi, 'Chi')
        ])
      ]),
    ], child: const BillsApp()));
