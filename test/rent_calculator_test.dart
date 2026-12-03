import 'package:flutter_test/flutter_test.dart';
import 'package:nakshatra_homestay/core/utils/rent_calculator.dart';
import 'package:nakshatra_homestay/models/member_model.dart';
import 'package:nakshatra_homestay/models/payment_model.dart';

void main() {
  group('RentCalculator dynamic cycle & reminder tests', () {
    final vignesh = Member(
      id: 'm1',
      uniqueId: 'NH-KWD-001',
      name: 'Vignesh',
      phone: '9876543210',
      address: 'Kowdiar',
      hostelId: 'h1',
      hostelName: 'Nakshatra Kowdiar',
      roomNumber: '101',
      joinDate: DateTime(2026, 12, 5),
      monthlyRent: 6000,
    );

    test('Dec 5 joiner with Cycle 1 paid gets reminder on Jan 4 (1 day before Jan 5)', () {
      final cycle1Paid = [
        RentPayment(
          id: 'p1',
          memberId: 'm1',
          memberName: 'Vignesh',
          hostelId: 'h1',
          amount: 6000,
          cycleIndex: 1,
          cycleLabel: 'Dec 2026',
          paidAt: DateTime(2026, 12, 5),
          gateway: 'Razorpay',
          transactionId: 'txn_1',
        ),
      ];

      final jan4 = RentCalculator.evaluate(
        member: vignesh,
        memberPayments: cycle1Paid,
        referenceDate: DateTime(2027, 1, 4),
      );
      expect(jan4.pendingMonths, 0);
      expect(jan4.isReminderDay, isTrue);
      expect(jan4.nextDueDate, DateTime(2027, 1, 5));

      final jan5 = RentCalculator.evaluate(
        member: vignesh,
        memberPayments: cycle1Paid,
        referenceDate: DateTime(2027, 1, 5),
      );
      expect(jan5.pendingMonths, 1);
      expect(jan5.isDueToday, isTrue);
      expect(jan5.totalPendingAmount, 6000);
    });

    test('Calculates 3 months pending when 3 cycles have started and none are paid', () {
      final feb10 = RentCalculator.evaluate(
        member: vignesh,
        memberPayments: const [],
        referenceDate: DateTime(2027, 2, 10),
      );
      expect(feb10.pendingMonths, 3);
      expect(feb10.totalPendingAmount, 18000);
      expect(feb10.isOverdue, isTrue);
    });
  });
}
