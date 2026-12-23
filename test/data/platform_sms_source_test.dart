import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:scroll/src/data/sources/platform_sms_source.dart';
import 'package:scroll/src/domain/entities/sms_entities.dart';
import 'package:scroll/src/platform/android_sms_channel.dart';
import 'package:scroll/src/platform/sms_pigeon.g.dart';

class _MockAndroidSmsChannel extends Mock implements AndroidSmsChannel {}

void main() {
  late _MockAndroidSmsChannel channel;
  late StreamController<SmsMessageDto> incomingController;
  late StreamController<SendStatusEvent> statusController;
  late StreamController<bool> roleController;
  late StreamController<ComposeTargetDto> composeController;

  setUp(() {
    channel = _MockAndroidSmsChannel();
    incomingController = StreamController<SmsMessageDto>.broadcast();
    statusController = StreamController<SendStatusEvent>.broadcast();
    roleController = StreamController<bool>.broadcast();
    composeController = StreamController<ComposeTargetDto>.broadcast();

    when(() => channel.isSupported).thenReturn(true);
    when(() => channel.ensureInitialized()).thenReturn(null);
    when(() => channel.onSmsReceivedStream)
        .thenAnswer((_) => incomingController.stream);
    when(() => channel.onSendStatusStream)
        .thenAnswer((_) => statusController.stream);
    when(() => channel.onRoleChangedStream)
        .thenAnswer((_) => roleController.stream);
    when(() => channel.onComposeRequestedStream)
        .thenAnswer((_) => composeController.stream);
    when(() => channel.dispose()).thenReturn(null);
  });

  tearDown(() async {
    await incomingController.close();
    await statusController.close();
    await roleController.close();
    await composeController.close();
  });

  test('delegates Android calls via AndroidSmsChannel and classifies incoming messages',
      () async {
    final anchor = DateTime(2026, 12, 22, 12, 0);
    final source = PlatformSmsSource(channel: channel, clock: () => anchor);

    verify(() => channel.ensureInitialized()).called(1);

    when(() => channel.isDefaultSmsApp()).thenAnswer((_) async => true);
    expect(await source.isDefaultSmsApp(), isTrue);

    when(
      () => channel.sendSms(
        address: '+919820112233',
        body: 'Hello!',
        subscriptionId: 1,
      ),
    ).thenAnswer(
      (_) async => SendResultDto(
        success: true,
        messageId: 501,
        threadId: 10,
      ),
    );

    final sent = await source.sendSms(
      address: '+919820112233',
      body: 'Hello!',
      subscriptionId: 1,
    );
    expect(sent.id, 501);
    expect(sent.threadId, 10);
    expect(sent.status, SmsStatus.sending);

    final received = <SmsMessage>[];
    final sub = source.watchIncomingSms().listen(received.add);
    incomingController.add(
      SmsMessageDto(
        id: 777,
        threadId: 22,
        address: 'JM-SWIGGY',
        body: '482910 is your Swiggy OTP to login.',
        timestampMs: anchor.millisecondsSinceEpoch,
        isIncoming: true,
        boxType: 1,
        status: SmsStatusDto.received,
        isRead: false,
        isMms: false,
        attachmentUris: const <String>[],
      ),
    );
    await pumpEventQueue();
    expect(received, hasLength(1));
    expect(received.first.tab, SmsTab.otp);
    expect(received.first.otpCode, '482910');

    await sub.cancel();
    await source.dispose();
  });

  test('guards calls safely when platform is unsupported (Web/non-Android)',
      () async {
    final unsupported = _MockAndroidSmsChannel();
    when(() => unsupported.isSupported).thenReturn(false);
    when(() => unsupported.dispose()).thenReturn(null);

    final source = PlatformSmsSource(channel: unsupported);
    verifyNever(() => unsupported.ensureInitialized());

    expect(await source.isDefaultSmsApp(), isFalse);
    expect(await source.getThreads(), isEmpty);
    expect(await source.getSimCards(), isEmpty);
    expect(
      () => source.sendSms(address: '+919820112233', body: 'hi'),
      throwsA(isA<PlatformSmsException>()),
    );

    await source.dispose();
  });
}
