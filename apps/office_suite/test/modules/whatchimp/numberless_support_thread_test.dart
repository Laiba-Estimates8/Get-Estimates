import 'package:flutter_test/flutter_test.dart';
import 'package:office_suite/models/ticket_model.dart';

TicketModel thread({
  DateTime? lastCustomerMessageAt,
  DateTime? sessionExpiresAt,
  String handlingMode = 'ai',
}) => TicketModel(
  id: 'wa-thread-customer-42',
  subject: 'WhatsApp conversation',
  statusKey: 'open',
  preview: 'Customer needs an estimate',
  sourceChannel: 'whatsapp',
  handlingMode: handlingMode,
  labels: const ['quotation'],
  lastCustomerMessageAt: lastCustomerMessageAt,
  sessionExpiresAt: sessionExpiresAt,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

void main() {
  test(
    'numberless WhatsApp thread exposes operational identity and labels',
    () {
      final ticket = thread(handlingMode: 'human');

      expect(ticket.isWhatsApp, isTrue);
      expect(ticket.isHumanControlled, isTrue);
      expect(ticket.labels, contains('quotation'));
      expect(ticket.channelLabel, 'WhatsApp');
    },
  );

  test('known expired service window requires an approved template', () {
    final now = DateTime(2026, 9, 1, 12);
    final ticket = thread(
      lastCustomerMessageAt: now.subtract(const Duration(hours: 25)),
    );

    expect(ticket.isWhatsAppServiceWindowOpenAt(now), isFalse);
  });

  test('recent inbound activity keeps the service window open', () {
    final now = DateTime(2026, 9, 1, 12);
    final ticket = thread(
      lastCustomerMessageAt: now.subtract(const Duration(hours: 2)),
    );

    expect(ticket.isWhatsAppServiceWindowOpenAt(now), isTrue);
  });

  test('legacy threads remain usable until timestamp migration completes', () {
    expect(
      thread().isWhatsAppServiceWindowOpenAt(DateTime(2026, 9, 1)),
      isTrue,
    );
  });
}
