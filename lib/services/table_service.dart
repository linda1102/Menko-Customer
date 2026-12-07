
class TableService {
  static String tableNumber = '';

  static void initialize() {
    final value = Uri.base.queryParameters['table'];

    if (value != null && value.trim().isNotEmpty) {
      tableNumber = value.trim();
    }
  }

  static void setTableNumber(String value) {
    tableNumber = value.trim();
  }

  static bool get hasTableNumber => tableNumber.isNotEmpty;
}
