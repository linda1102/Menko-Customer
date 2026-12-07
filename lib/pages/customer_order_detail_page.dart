
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../config/app_colors.dart';
import '../../services/cart_service.dart';

class CustomerProductDetailPage extends StatefulWidget {
  final Map<String, dynamic> product;

  const CustomerProductDetailPage({
    super.key,
    required this.product,
  });

  @override
  State<CustomerProductDetailPage> createState() =>
      _CustomerProductDetailPageState();
}

class _CustomerProductDetailPageState
    extends State<CustomerProductDetailPage> {
  int _quantity = 1;
  String? _variant;

  final TextEditingController _noteController =
      TextEditingController();

  String _formatPrice(dynamic price) {
    final value = num.tryParse(price.toString())?.toInt() ?? 0;

    return 'Rp${value.toString().replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (match) => '${match[1]}.',
    )}';
  }

  int get _price {
    return num.tryParse(
          widget.product['price'].toString(),
        )?.toInt() ??
        0;
  }

  int get _stock {
    return num.tryParse(
          widget.product['stock'].toString(),
        )?.toInt() ??
        0;
  }

  bool get _isDrink {
    final category = widget.product['category'];

    String categoryName = '';

    if (category is Map) {
      categoryName = category['name']?.toString() ?? '';
    } else if (category != null) {
      categoryName = category.toString();
    }

    if (categoryName.isEmpty) {
      categoryName =
          widget.product['categoryName']?.toString() ??
          widget.product['category_name']?.toString() ??
          '';
    }

    return categoryName.trim().toLowerCase() == 'minuman';
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  void _addToCart() {
    if (_isDrink && _variant == null) {
      _showMessage(
        'Silakan pilih varian minuman terlebih dahulu.',
      );
      return;
    }

    if (_stock <= 0 || _quantity > _stock) {
      _showMessage('Stok produk tidak mencukupi.');
      return;
    }

    final success = CartService.instance.addProduct(
      widget.product,
      quantity: _quantity,
      variant: _variant,
      note: _noteController.text,
    );

    if (!success) {
      _showMessage(
        'Produk ini sudah ada di keranjang dengan varian atau catatan berbeda. Selesaikan pesanan produk tersebut terlebih dahulu.',
      );
      return;
    }

    Navigator.pop(context);
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: GoogleFonts.poppins(fontSize: 12),
        ),
        backgroundColor: AppColors.error,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Widget _buildVariantOption(String value, String title) {
    final selected = _variant == value;

    return Expanded(
      child: InkWell(
        onTap: () {
          setState(() {
            _variant = value;
          });
        },
        borderRadius: BorderRadius.circular(11),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 13),
          decoration: BoxDecoration(
            color: selected
                ? AppColors.backgroundSoft
                : Colors.white,
            borderRadius: BorderRadius.circular(11),
            border: Border.all(
              color: selected
                  ? AppColors.primary
                  : AppColors.border,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                selected
                    ? Icons.radio_button_checked
                    : Icons.radio_button_off,
                size: 17,
                color: AppColors.primary,
              ),
              const SizedBox(width: 7),
              Text(
                title,
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final name = widget.product['name']?.toString() ?? '-';
    final description =
        widget.product['description']?.toString() ?? '';
    final imageUrl =
        widget.product['imageUrl']?.toString() ?? '';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(
            Icons.arrow_back_rounded,
            color: AppColors.textPrimary,
          ),
        ),
        title: Text(
          'Detail Produk',
          style: GoogleFonts.poppins(
            color: AppColors.textPrimary,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 25),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Container(
                width: double.infinity,
                height: 260,
                color: AppColors.backgroundSoft,
                child: imageUrl.isNotEmpty
                    ? Image.network(
                        imageUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return const Icon(
                            Icons.restaurant_rounded,
                            color: AppColors.primary,
                            size: 65,
                          );
                        },
                      )
                    : const Icon(
                        Icons.restaurant_rounded,
                        color: AppColors.primary,
                        size: 65,
                      ),
              ),
            ),
            const SizedBox(height: 22),
            Text(
              name,
              style: GoogleFonts.poppins(
                color: AppColors.textPrimary,
                fontSize: 21,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _formatPrice(_price),
              style: GoogleFonts.poppins(
                color: AppColors.primary,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 22),
            Text(
              'Deskripsi',
              style: GoogleFonts.poppins(
                color: AppColors.textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              description.isEmpty
                  ? 'Belum ada deskripsi produk.'
                  : description,
              style: GoogleFonts.poppins(
                color: AppColors.textSecondary,
                fontSize: 12,
                height: 1.7,
              ),
            ),
            if (_isDrink) ...[
              const SizedBox(height: 25),
              Text(
                'Pilih Varian',
                style: GoogleFonts.poppins(
                  color: AppColors.textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  _buildVariantOption('cold', 'Dingin'),
                  const SizedBox(width: 10),
                  _buildVariantOption('hot', 'Panas'),
                ],
              ),
            ],
            const SizedBox(height: 22),
            Text(
              'Catatan Pesanan',
              style: GoogleFonts.poppins(
                color: AppColors.textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 9),
            TextField(
              controller: _noteController,
              maxLength: 255,
              maxLines: 3,
              style: GoogleFonts.poppins(
                fontSize: 12,
                color: AppColors.textPrimary,
              ),
              decoration: InputDecoration(
                hintText: 'Contoh: Es sedikit, tanpa gula...',
                hintStyle: GoogleFonts.poppins(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                ),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.all(13),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: AppColors.border,
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: AppColors.border,
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: AppColors.primary,
                  ),
                ),
                counterStyle: GoogleFonts.poppins(fontSize: 10),
              ),
            ),
            const SizedBox(height: 15),
            const Divider(color: AppColors.border),
            const SizedBox(height: 15),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Jumlah Pesanan',
                  style: GoogleFonts.poppins(
                    color: AppColors.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Row(
                  children: [
                    _quantityButton(
                      icon: Icons.remove,
                      onTap: _quantity > 1
                          ? () => setState(() => _quantity--)
                          : null,
                    ),
                    SizedBox(
                      width: 42,
                      child: Text(
                        '$_quantity',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.poppins(
                          color: AppColors.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    _quantityButton(
                      icon: Icons.add,
                      onTap: _quantity < _stock
                          ? () => setState(() => _quantity++)
                          : null,
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Subtotal',
                  style: GoogleFonts.poppins(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
                Text(
                  _formatPrice(_price * _quantity),
                  style: GoogleFonts.poppins(
                    color: AppColors.primary,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 15),
          child: SizedBox(
            height: 52,
            child: ElevatedButton(
              onPressed: _stock > 0 ? _addToCart : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                disabledBackgroundColor: AppColors.border,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(
                'Tambah ke Keranjang',
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _quantityButton({
    required IconData icon,
    required VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(9),
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: AppColors.backgroundSoft,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: AppColors.border),
        ),
        child: Icon(
          icon,
          size: 17,
          color: onTap == null
              ? AppColors.textSecondary
              : AppColors.primary,
        ),
      ),
    );
  }
}
