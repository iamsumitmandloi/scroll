import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scroll/src/data/sources/fake_sms_source.dart';
import 'package:scroll/src/domain/entities/sms_entities.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('loads assets/demo_sms.json with 2 SIMs, 14 threads, and 45 messages',
      () async {
    final anchor = DateTime(2026, 12, 22, 12, 0);
    final source = FakeSmsSource(
      bundle: rootBundle,
      clock: () => anchor,
    );

    final sims = await source.getSimCards();
    expect(sims.length, 2);
    expect(sims.map((s) => s.displayName), containsAll(<String>['Jio 5G', 'Airtel']));

    final threads = await source.getThreads(page: 0, pageSize: 50);
    expect(threads.length, 14);
    expect(threads.where((t) => t.isPinned).length, 2);

    final allMessages = await source.getAllMessages();
    expect(allMessages.length, 45);

    // Verify classification covers personal, transactions, otp, and promos.
    expect(
      allMessages.any((m) => m.tab == SmsTab.personal),
      isTrue,
    );
    expect(
      allMessages.any((m) => m.tab == SmsTab.transactions),
      isTrue,
    );
    expect(
      allMessages.any((m) => m.tab == SmsTab.otp && m.otpCode == '482910'),
      isTrue,
    );
    expect(
      allMessages.any((m) => m.tab == SmsTab.promos && m.address == 'AD-BAJAJF'),
      isTrue,
    );
  });

  test('supports in-memory send, incoming simulation, read, and delete without disk IO',
      () async {
    final anchor = DateTime(2026, 12, 22, 12, 0);
    final source = FakeSmsSource(
      bundle: rootBundle,
      clock: () => anchor,
    );

    final sent = await source.sendSms(
      address: '+919820112233',
      body: 'On my way!',
      subscriptionId: 1,
    );
    expect(sent.status, SmsStatus.sent);
    expect(sent.threadId, 1);

    final scheduled = await source.sendSms(
      address: '+919820112233',
      body: 'Happy birthday!',
      scheduledAt: anchor.add(const Duration(hours: 2)),
    );
    expect(scheduled.status, SmsStatus.scheduled);

    final incomingEvents = <SmsMessage>[];
    final sub = source.watchIncomingSms().listen(incomingEvents.add);

    final injected = await source.simulateIncomingSms(
      address: 'AD-HDFCBK',
      body: 'Rs.199.00 debited from A/C XX1234 to VPA zomato@hdfcbank Ref 435699887766',
      subscriptionId: 1,
    );
    await pumpEventQueue();
    expect(incomingEvents, hasLength(1));
    expect(injected.tab, SmsTab.transactions);

    await source.markThreadRead(4);
    final hdfcMessages = await source.getMessages(4, page: 0, pageSize: 50);
    expect(hdfcMessages.every((m) => m.isRead), isTrue);

    await source.deleteMessage(sent.id);
    expect(await source.getMessageById(sent.id), isNull);

    await sub.cancel();
    await source.dispose();
  });
}
