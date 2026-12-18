import 'package:flutter_test/flutter_test.dart';
import 'package:irrikart/models/rfq_data.dart';
import 'package:irrikart/screens/rfq/views/quote_requests_screen.dart';

void main() {
  test('rfq WhatsApp message lists product, quantity, requirements, ref', () {
    final rfq = QuoteRequest(
      id: 'rfq_1',
      status: 'NEW',
      quantity: 50,
      requirements: ' Deliver to Jaipur ',
      createdAt: DateTime(2026),
    );
    expect(
      rfqWhatsAppMessage(rfq, productName: 'Drip Kit'),
      'Hi IrriKart, I just requested a bulk quote.\n'
      'Product: Drip Kit\n'
      'Quantity: 50\n'
      'Requirements: Deliver to Jaipur\n'
      'Ref: rfq_1',
    );
  });
}
