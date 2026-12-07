import 'package:flutter/material.dart';

import '../config/app_colors.dart';
import '../pages/customer_home_page.dart';
import '../pages/customer_menu_page.dart';
import '../pages/customer_cart_page.dart';
import '../pages/customer_order_page.dart';

class CustomerBottomNav extends StatelessWidget {
  final int currentIndex;
  final Function(int) onTap;

  const CustomerBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  static const List<IconData> icons = [
    Icons.home_rounded,
    Icons.restaurant_menu_rounded,
    Icons.shopping_bag_rounded,
    Icons.receipt_long_rounded,
  ];

  static const List<String> labels = [
    'Beranda',
    'Menu',
    'Keranjang',
    'Pesanan',
  ];

  void _navigate(BuildContext context, int index) {
    if (index == currentIndex) return;

    late final Widget page;

    switch (index) {
      case 0:
        page = const CustomerHomePage();
        break;
      case 1:
        page = const CustomerMenuPage();
        break;
      case 2:
        page = const CustomerCartPage();
        break;
      case 3:
        page = const CustomerOrderPage();
        break;
      default:
        return;
    }

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => page,
      ),
    );

    onTap(index);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(
            color: Colors.grey.shade200,
            width: 1,
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 8,
            vertical: 8,
          ),
          child: Row(
            children: List.generate(
              icons.length,
              (index) {
                final isSelected = currentIndex == index;

                return Expanded(
                  child: InkWell(
                    onTap: () => _navigate(context, index),
                    borderRadius: BorderRadius.circular(16),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 8,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            icons[index],
                            size: 24,
                            color: isSelected
                                ? AppColors.primary
                                : Colors.grey.shade500,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            labels[index],
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: isSelected
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                              color: isSelected
                                  ? AppColors.primary
                                  : Colors.grey.shade500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}