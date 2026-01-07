import 'package:flutter/material.dart';

enum PaymentMethod { cod, online }

class PaymentProvider with ChangeNotifier {
  PaymentMethod _selectedMethod = PaymentMethod.cod;

  PaymentMethod get selectedMethod => _selectedMethod;

  void setPaymentMethod(PaymentMethod method) {
    _selectedMethod = method;
    notifyListeners();
  }
}
