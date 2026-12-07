import 'package:shared_preferences/shared_preferences.dart';

class CustomerOrderService {
  static const String _storageKey = 'customer_order_codes';

  static Future<void> saveOrderCode(String orderCode) async {
    final code = orderCode.trim();

    if (code.isEmpty || code == '-') return;

    final preferences = await SharedPreferences.getInstance();
    final orderCodes = preferences.getStringList(_storageKey) ?? [];

    orderCodes.remove(code);
    orderCodes.insert(0, code);

    await preferences.setStringList(_storageKey, orderCodes);
  }

  static Future<List<String>> getOrderCodes() async {
    final preferences = await SharedPreferences.getInstance();
    return preferences.getStringList(_storageKey) ?? [];
  }
}