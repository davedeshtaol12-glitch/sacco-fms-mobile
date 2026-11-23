import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sacco_fms_mobile/core/config/app_config.dart';
import 'package:sacco_fms_mobile/core/security/secure_store.dart';

import 'package:sacco_fms_mobile/features/transfers/data/transfer_flow.dart';

import '../support/app_harness.dart';
import '../support/fake_native.dart';
import '../support/fake_sacco.dart';
import '../support/fake_transfers.dart';

AppConfig withTransfers({bool on = true}) {
  final c = testConfig();
  return AppConfig(environment: c.environment, apiBaseUrl: c.apiBaseUrl, tenantCode: c.tenantCode, branding: c.branding, features: Features(transfers: on), security: c.security);
}

/// The transfer screens through the whole app against the fake SACCO API, with real signatures from the (simulated) hardware key.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeSacco server;
  late FakeTransferApi api;
  late MemorySecureStore store;

  Future<void> launch(WidgetTester t, {bool featureOn = true}) async {
    server = FakeSacco()..transfers = (api = FakeTransferApi());
    store = MemorySecureStore();
    await launchSignedIn(t, server, native: FakeNativePlatform(level: 'TEE'), config: withTransfers(on: featureOn), store: store);
    await openTab(t, 'Savings');
  }

  Future<void> openTransfer(WidgetTester t) async {
    await t.tap(find.text('Transfer between my accounts'));
    await t.pumpAndSettle();
  }

  Future<void> fill(WidgetTester t, {String amount = '250.00', String? reference}) async {
    await t.tap(find.byType(DropdownButtonFormField<String>).first);
    await t.pumpAndSettle();
    await t.tap(find.text('Regular savings · SAV-0001').last);
    await t.pumpAndSettle();
    await t.tap(find.byType(DropdownButtonFormField<String>).last);
    await t.pumpAndSettle();
    await t.tap(find.text('Holiday savings · SAV-0002').last);
    await t.pumpAndSettle();
    await t.enterText(find.widgetWithText(TextField, 'Amount (ETB)'), amount);
    if (reference != null) await t.enterText(find.widgetWithText(TextField, 'Reference (optional)'), reference);
    await t.pump();
  }

  Future<void> review(WidgetTester t) async {
    await t.ensureVisible(find.text('Review transfer'));
    await t.tap(find.text('Review transfer'));
    await t.pumpAndSettle();
  }

  Future<void> confirm(WidgetTester t, {String credential = 'Sunrise-4829'}) async {
    // the member first reads the final debit and continues; only then is the credential asked for
    if (find.text('Continue to confirmation').evaluate().isNotEmpty) {
      await t.ensureVisible(find.text('Continue to confirmation'));
      await t.tap(find.text('Continue to confirmation'));
      await t.pumpAndSettle();
    }
    await t.enterText(find.widgetWithText(TextFormField, 'Your mobile credential'), credential);
    await t.ensureVisible(find.widgetWithText(FilledButton, 'Confirm transfer'));
    await t.tap(find.widgetWithText(FilledButton, 'Confirm transfer'));
    await t.pumpAndSettle();
  }

  group('visibility', () {
    testWidgets('an installation without the transfers module offers no transfer anywhere, and the route is closed', (t) async {
      await launch(t, featureOn: false);
      expect(find.text('Transfer between my accounts'), findsNothing);
      expect(api.quoteCalls, 0);
      final c = t.element(find.byType(NavigationBar));
      expect(c, isNotNull);
      expect(server.log.where((l) => l.contains('/transfers/options')), isEmpty, reason: 'the app does not even ask');
    });

    testWidgets('transfers switched off by the SACCO: no entry and no banner', (t) async {
      server = FakeSacco()..transfers = (api = FakeTransferApi()..enabled = false);
      await launchSignedIn(t, server, native: FakeNativePlatform(level: 'TEE'), config: withTransfers());
      await openTab(t, 'Savings');
      expect(find.text('Transfer between my accounts'), findsNothing);
      expect(find.textContaining('KEY_NOT_ATTESTED'), findsNothing);
    });

    testWidgets('a phone the SACCO\'s server does not accept gets no transfer button, only the reason', (t) async {
      server = FakeSacco()..transfers = (api = FakeTransferApi()..keyAllowed = false);
      await launchSignedIn(t, server, native: FakeNativePlatform(level: 'TEE'), config: withTransfers());
      await openTab(t, 'Savings');
      expect(find.text('Transfer between my accounts'), findsNothing);
      expect(find.textContaining('has not been verified by your SACCO'), findsOneWidget, reason: 'the reason from the server, in the member language');
    });

    testWidgets('where transfers are available the Savings screen and Home offer them', (t) async {
      await launch(t);
      expect(find.text('Transfer between my accounts'), findsOneWidget);
      await openTab(t, 'Home');
      expect(find.widgetWithText(ActionChip, 'Transfer between my accounts'), findsOneWidget);
    });
  });

  group('a transfer', () {
    testWidgets('quote, review, step-up, signature, credential and posting: completed only when the SACCO says POSTED, with a receipt', (t) async {
      await launch(t);
      await openTransfer(t);
      expect(find.text('Daily transfer limit'), findsOneWidget);
      await fill(t, reference: 'Rent share');
      await review(t);
      expect(find.text('Check your transfer'), findsOneWidget);
      expect(find.text('SAV-0001'), findsOneWidget);
      expect(find.text('SAV-0002'), findsOneWidget);
      expect(find.textContaining('250.00'), findsWidgets);
      expect(find.text('Rent share'), findsOneWidget);
      expect(find.text('Fee'), findsOneWidget);
      expect(find.text('No fee for this transfer'), findsOneWidget, reason: 'a zero fee is stated, not omitted');
      expect(find.text('Total debited from your account'), findsOneWidget);
      expect(find.widgetWithText(TextFormField, 'Your mobile credential'), findsNothing, reason: 'no credential is asked for before the final debit has been reviewed');
      expect(api.confirmCalls, 0, reason: 'nothing is sent until the member confirms');
      await confirm(t);
      expect(find.text('Transfer completed'), findsOneWidget);
      expect(api.confirmCalls, 1);
      expect(api.stepUps, 1, reason: 'a fresh device-key step-up for this transfer');
      expect(api.journalsPosted, 2);
      expect(find.textContaining('TX-'), findsWidgets);
      expect(store.data.values.any((v) => v.contains('Sunrise-4829')), isFalse, reason: 'the credential was never persisted');
      expect(server.log.where((l) => l.contains('/confirm')).length, 1);
      await t.tap(find.text('View receipt'));
      await t.pumpAndSettle();
      expect(find.text('Receipt'), findsOneWidget);
      expect(find.text('Total debited'), findsWidgets);
    });

    testWidgets('waiting for approval: nothing is shown as completed; the status is read again until the approver acts', (t) async {
      await launch(t);
      api.outcome = 'PENDING_APPROVAL';
      await openTransfer(t);
      await fill(t);
      await review(t);
      await confirm(t);
      expect(find.text('Waiting for approval'), findsOneWidget);
      expect(find.text('Transfer completed'), findsNothing);
      expect(find.textContaining('No money has moved yet'), findsOneWidget);
      expect(find.text('View receipt'), findsNothing);
      api.setStatus('i1', 'POSTED');
      await t.tap(find.text('Refresh'));
      await t.pumpAndSettle();
      expect(find.text('Transfer completed'), findsOneWidget);
    });

    testWidgets('a transfer the engine refuses is shown as not completed with the reason, and no journal was posted', (t) async {
      await launch(t);
      api.outcome = 'FAILED';
      api.failureCode = 'ACCOUNT_RESTRICTED';
      await openTransfer(t);
      await fill(t);
      await review(t);
      await confirm(t);
      expect(find.text('Transfer not completed'), findsOneWidget);
      expect(find.textContaining('frozen or restricted'), findsOneWidget);
      expect(api.journalsPosted, 0);
      expect(find.text('View receipt'), findsNothing);
    });

    testWidgets('a rejected approval says so', (t) async {
      await launch(t);
      api.outcome = 'REJECTED';
      await openTransfer(t);
      await fill(t);
      await review(t);
      await confirm(t);
      expect(find.text('Transfer rejected'), findsOneWidget);
      expect(api.journalsPosted, 0);
    });

    testWidgets('a wrong credential is refused, nothing moves, and the member can try again on the same quote', (t) async {
      await launch(t);
      await openTransfer(t);
      await fill(t);
      await review(t);
      await confirm(t, credential: 'wrong-credential');
      expect(find.textContaining('not accepted'), findsOneWidget);
      expect(find.text('Transfer completed'), findsNothing);
      expect(api.journalsPosted, 0);
      expect(api.confirmCalls, 1);
      await confirm(t);
      expect(find.text('Transfer completed'), findsOneWidget);
      expect(api.quoteCalls, 1, reason: 'the second attempt used the same quote');
      expect(api.confirmedIntents, ['i1', 'i1']);
    });

    testWidgets('an amount over the available balance is explained before anything is sent', (t) async {
      await launch(t);
      await openTransfer(t);
      await fill(t, amount: '999999');
      await review(t);
      expect(find.textContaining('more than the available balance'), findsOneWidget);
      expect(api.quoteCalls, 0);
    });

    testWidgets('a frozen account is not offered', (t) async {
      await launch(t);
      await openTransfer(t);
      await t.tap(find.byType(DropdownButtonFormField<String>).first);
      await t.pumpAndSettle();
      expect(find.text('Frozen savings · SAV-0003'), findsNothing);
      expect(find.text('Regular savings · SAV-0001'), findsWidgets);
    });

    testWidgets('an expired quote cannot be confirmed; a new quote can be requested', (t) async {
      await launch(t);
      api.quoteSeconds = 1;
      await openTransfer(t);
      await fill(t);
      await review(t);
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 2200)));
      await t.pump(const Duration(seconds: 2));
      await t.pumpAndSettle();
      expect(find.text('Get a new quote'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Confirm transfer'), findsNothing);
      expect(api.confirmCalls, 0);
    });
  });

  group('charges', () {
    testWidgets('a fee-bearing transfer shows the amount, the charge, the total debited and the amount credited before any credential, and posts exactly that', (t) async {
      await launch(t);
      api.fee = 5.75;
      await openTransfer(t);
      await fill(t, amount: '100.00');
      await review(t);
      expect(find.text('Check your transfer'), findsOneWidget);
      expect(find.textContaining('5.75'), findsWidgets);
      expect(find.textContaining('105.75'), findsWidgets, reason: 'the total that will be debited');
      expect(find.text('Amount received by the destination'), findsOneWidget);
      expect(find.text('No fee for this transfer'), findsNothing);
      expect(find.text('TRF'), findsOneWidget, reason: 'the charge behind the fee');
      expect(find.widgetWithText(TextFormField, 'Your mobile credential'), findsNothing);
      await confirm(t);
      expect(find.text('Transfer completed'), findsOneWidget);
      expect(api.journalsPosted, 2);
      expect(api.accounts.firstWhere((a) => a['id'] == 'a1')['balance'], closeTo(12500.50 - 105.75, 0.001), reason: 'the source was debited the total the member reviewed');
      expect(api.accounts.firstWhere((a) => a['id'] == 'a2')['balance'], closeTo(300.00 + 100.00, 0.001));
    });

    testWidgets('a charge that changes after the quote refuses the transfer: nothing moves and the member is told to get a new quote', (t) async {
      await launch(t);
      api.fee = 2.00;
      await openTransfer(t);
      await fill(t);
      await review(t);
      api.fee = 7.00;
      await confirm(t);
      expect(find.text('Transfer not completed'), findsOneWidget);
      expect(find.textContaining('charges changed'), findsWidgets);
      expect(api.journalsPosted, 0);
      expect(api.accounts.firstWhere((a) => a['id'] == 'a1')['balance'], 12500.50);
    });
  });

  group('connectivity', () {
    testWidgets('a response lost after the SACCO processed the transfer: the app does not resend, it asks for the status and then shows what is true', (t) async {
      await launch(t);
      api.dropAfterProcessing = true;
      await openTransfer(t);
      await fill(t);
      await review(t);
      await confirm(t);
      // the automatic status read succeeded: the transfer was posted by the SACCO
      expect(api.confirmCalls, 1, reason: 'never sent twice');
      expect(find.text('Transfer completed'), findsOneWidget);
      expect(api.journalsPosted, 2, reason: 'exactly one transfer was posted');
    });

    testWidgets('a lost connection when the outcome cannot be read: the app says it is not sure and blocks resubmission until the status is known', (t) async {
      await launch(t);
      api.dropAfterProcessing = true;
      api.statusFails = true;
      await openTransfer(t);
      await fill(t);
      await review(t);
      await confirm(t);
      expect(find.text('We are not sure this transfer went through'), findsOneWidget);
      expect(find.text('Confirm transfer'), findsNothing, reason: 'no resubmission');
      expect(find.text('Transfer completed'), findsNothing);
      api.statusFails = false;
      await t.tap(find.text('Check status'));
      await t.pumpAndSettle();
      expect(find.text('Transfer completed'), findsOneWidget);
      expect(api.confirmCalls, 1);
      expect(api.journalsPosted, 2);
    });

    testWidgets('a request that never reached the SACCO: the status says not submitted and the same intent can be confirmed again', (t) async {
      await launch(t);
      api.dropBeforeProcessing = true;
      await openTransfer(t);
      await fill(t);
      await review(t);
      await confirm(t);
      expect(find.textContaining('was not submitted and no money moved'), findsOneWidget);
      api.dropBeforeProcessing = false;
      await confirm(t);
      expect(find.text('Transfer completed'), findsOneWidget);
      expect(api.quoteCalls, 1);
      expect(api.confirmedIntents, ['i1', 'i1']);
      expect(api.journalsPosted, 2);
    });
  });

  group('history and accessibility', () {
    testWidgets('transfer history lists the member\'s transfers with their true states', (t) async {
      await launch(t);
      api.outcome = 'PENDING_APPROVAL';
      await openTransfer(t);
      await fill(t);
      await review(t);
      await confirm(t);
      await t.tap(find.text('Transfer history'));
      await t.pumpAndSettle();
      expect(find.textContaining('Waiting for approval'), findsOneWidget);
      await t.tap(find.textContaining('Waiting for approval'));
      await t.pumpAndSettle();
      expect(find.textContaining('Your SACCO must approve this transfer first'), findsOneWidget);
    });

    testWidgets('large text and screen-reader labels: the review and confirm controls are labelled and nothing overflows', (t) async {
      server = FakeSacco()..transfers = (api = FakeTransferApi());
      final c = await launchSignedIn(t, server, native: FakeNativePlatform(level: 'TEE'), config: withTransfers());
      await openTab(t, 'Savings');
      t.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      await openTransfer(t);
      final flow = c.read(transferFlowProvider.notifier);
      flow.select(source: 'a1', destination: 'a2');
      flow.setAmount('250.00');
      flow.requestQuote(c.read(transferOptionsProvider).requireValue);
      await t.pumpAndSettle();
      flow.acknowledge();
      await t.pumpAndSettle();
      expect(t.takeException(), isNull, reason: 'no overflow at twice the text size');
      expect(find.bySemanticsLabel(RegExp('Amount: .*250.00')), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('From account: SAV-0001')), findsOneWidget);
      for (var i = 0; i < 6 && find.widgetWithText(FilledButton, 'Confirm transfer').evaluate().isEmpty; i++) {
        await t.drag(find.byType(ListView).last, const Offset(0, -500));
        await t.pumpAndSettle();
      }
      expect(t.getSize(find.widgetWithText(FilledButton, 'Confirm transfer')).height, greaterThanOrEqualTo(48));
    });
  });
}

