import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../config/app_colors.dart';
import '../../services/api.dart';
import '../../services/cart_service.dart';
import '../../services/table_service.dart';
import '../../services/customer_order_service.dart';
import '../pages/customer_order_page.dart';

class CustomerCheckoutPage extends StatefulWidget {
  const CustomerCheckoutPage({super.key});

  @override
  State<CustomerCheckoutPage> createState() =>
      _CustomerCheckoutPageState();
}

class _CustomerCheckoutPageState extends State<CustomerCheckoutPage> {
  String _paymentMethod = 'qris';
  bool _isSubmitting = false;

  int? _pendingQrisOrderId;
  String? _pendingQrisOrderCode;

  final CartService _cart = CartService.instance;

  static const String _temporaryTableNumber = '01';

  String get _tableNumber {
    final table = TableService.tableNumber.trim();
    return table.isEmpty ? _temporaryTableNumber : table;
  }

  String formatRupiah(num value) {
    final formatted = value.toInt().toString();

    return 'Rp${formatted.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => '.',
    )}';
  }

  String _getImageUrl(Map<String, dynamic> item) {
    final possibleKeys = [
      'imageUrl',
      'image_url',
      'photoUrl',
      'photo_url',
    ];

    for (final key in possibleKeys) {
      final value = item[key]?.toString().trim() ?? '';

      if (value.isNotEmpty && value != 'null') {
        return value;
      }
    }

    return '';
  }

  Widget _buildProductImage(String imageUrl) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(11),
      child: Container(
        width: 82,
        height: 82,
        color: AppColors.backgroundSoft,
        child: imageUrl.isNotEmpty
            ? Image.network(
                imageUrl,
                width: 82,
                height: 82,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) {
                  return const Icon(
                    Icons.restaurant_rounded,
                    color: AppColors.primary,
                    size: 32,
                  );
                },
              )
            : const Icon(
                Icons.restaurant_rounded,
                color: AppColors.primary,
                size: 32,
              ),
      ),
    );
  }

  void _openOrderPage(NavigatorState navigator) {
    navigator.pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => const CustomerOrderPage(),
      ),
      (route) => route.isFirst,
    );
  }

  Future<void> _createOrder() async {
    if (_isSubmitting) return;

    if (_cart.items.isEmpty) {
      _showMessage('Keranjang masih kosong.');
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      if (_paymentMethod == 'qris' &&
          _pendingQrisOrderId != null) {
        await _openQrisPayment(
          _pendingQrisOrderId!,
          _pendingQrisOrderCode ?? '-',
        );
        return;
      }

      final payload = {
        'tableNumber': _tableNumber,
        'paymentMethod': _paymentMethod,
        'items': _cart.items.map((item) {
          final note = item['note']?.toString().trim() ?? '';

          return {
            'productId': int.parse(item['id'].toString()),
            'quantity': (item['quantity'] as num).toInt(),
            'variant': item['variant'],
            'note': note.isEmpty ? null : note,
          };
        }).toList(),
      };

      final response = await ApiService.post('/orders', payload);
      final data = response['data'];

      if (data is! Map) {
        throw Exception('Data pesanan tidak valid.');
      }

      final orderId = int.tryParse(data['id'].toString());

      if (orderId == null) {
        throw Exception('ID pesanan tidak ditemukan.');
      }

      final orderCode = data['orderCode']?.toString() ?? '';

      if (orderCode.isEmpty || orderCode == 'null') {
        throw Exception('Kode pesanan tidak ditemukan.');
      }

      // Simpan kode agar pesanan tetap muncul di halaman Pesanan.
      await CustomerOrderService.saveOrderCode(orderCode);

      if (_paymentMethod == 'cash') {
        _cart.clearCart();

        if (!mounted) return;

        _showCashOrderDialog(orderCode);
        return;
      }

      _pendingQrisOrderId = orderId;
      _pendingQrisOrderCode = orderCode;

      await _openQrisPayment(orderId, orderCode);
    } catch (e) {
      if (!mounted) return;

      _showMessage(
        e.toString().replaceFirst('Exception: ', ''),
      );
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  Future<void> _openQrisPayment(
    int orderId,
    String orderCode,
  ) async {
    final response = await ApiService.post(
      '/transactions/$orderId',
      {},
    );

    final data = response['data'];

    if (data is! Map) {
      throw Exception('Data pembayaran tidak valid.');
    }

    final redirectUrl = data['redirectUrl']?.toString();

    if (redirectUrl == null || redirectUrl.isEmpty) {
      throw Exception('URL pembayaran Midtrans tidak ditemukan.');
    }

    final uri = Uri.tryParse(redirectUrl);

    if (uri == null || uri.scheme != 'https') {
      throw Exception('URL pembayaran tidak valid.');
    }

    final launched = await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    );

    if (!launched) {
      throw Exception(
        'Halaman pembayaran gagal dibuka. Silakan coba lagi.',
      );
    }

    if (!mounted) return;

    _showQrisPendingDialog(orderCode);
  }

  void _showQrisPendingDialog(String orderCode) {
    final navigator = Navigator.of(context);

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        bool isChecking = false;

        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.qr_code_2_rounded,
                    color: AppColors.primary,
                    size: 55,
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Menunggu Pembayaran',
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Selesaikan pembayaran melalui halaman Midtrans. Setelah itu, cek status pembayaran di sini atau pantau melalui halaman Pesanan.',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                      height: 1.6,
                    ),
                  ),
                  const SizedBox(height: 17),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      color: AppColors.backgroundSoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      children: [
                        Text(
                          'Kode Pesanan',
                          style: GoogleFonts.poppins(
                            fontSize: 10,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          orderCode,
                          style: GoogleFonts.poppins(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Meja $_tableNumber',
                          style: GoogleFonts.poppins(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          'Status: Menunggu pembayaran',
                          style: GoogleFonts.poppins(
                            fontSize: 10,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 17),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: isChecking
                          ? null
                          : () async {
                              setDialogState(() {
                                isChecking = true;
                              });

                              try {
                                final encodedCode =
                                    Uri.encodeComponent(orderCode);

                                final response = await ApiService.get(
                                  '/orders/track/$encodedCode',
                                );

                                final data = response['data'];

                                if (data is! Map) {
                                  throw Exception(
                                    'Data status pesanan tidak valid.',
                                  );
                                }

                                final transaction = data['transaction'];

                                final paymentStatus =
                                    transaction is Map
                                        ? transaction['paymentStatus']
                                            ?.toString()
                                            .toLowerCase()
                                        : null;

                                if (paymentStatus == 'paid') {
                                  if (!mounted) return;

                                  Navigator.pop(dialogContext);

                                  _cart.clearCart();
                                  _pendingQrisOrderId = null;
                                  _pendingQrisOrderCode = null;

                                  _showPaymentSuccessDialog(orderCode);
                                } else {
                                  setDialogState(() {
                                    isChecking = false;
                                  });

                                  _showMessage(
                                    'Pembayaran belum terkonfirmasi. Silakan tunggu sebentar lalu cek kembali.',
                                  );
                                }
                              } catch (e) {
                                setDialogState(() {
                                  isChecking = false;
                                });

                                _showMessage(
                                  e.toString().replaceFirst(
                                        'Exception: ',
                                        '',
                                      ),
                                );
                              }
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                          vertical: 13,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: isChecking
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : Text(
                              'Cek Status Pembayaran',
                              style: GoogleFonts.poppins(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                    ),
                  ),
                  TextButton(
                    onPressed: isChecking
                        ? null
                        : () {
                            Navigator.pop(dialogContext);
                            _openOrderPage(navigator);
                          },
                    child: Text(
                      'Lihat Pesanan',
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: isChecking
                        ? null
                        : () => Navigator.pop(dialogContext),
                    child: Text(
                      'Tutup',
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showPaymentSuccessDialog(String orderCode) {
    final navigator = Navigator.of(context);

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.check_circle_rounded,
                color: AppColors.success,
                size: 58,
              ),
              const SizedBox(height: 14),
              Text(
                'Pembayaran Berhasil!',
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Pembayaran pesanan kamu sudah terkonfirmasi. Kamu bisa melihat proses pesanan di halaman Pesanan.',
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 15),
              Text(
                'Kode Pesanan',
                style: GoogleFonts.poppins(
                  fontSize: 10,
                  color: AppColors.textSecondary,
                ),
              ),
              Text(
                orderCode,
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                    _openOrderPage(navigator);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: Text(
                    'Lihat Proses Pesanan',
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showCashOrderDialog(String orderCode) {
    final navigator = Navigator.of(context);

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.check_circle_rounded,
                color: AppColors.primary,
                size: 58,
              ),
              const SizedBox(height: 14),
              Text(
                'Pesanan Berhasil!',
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Pesanan kamu berhasil dikirim. Silakan lakukan pembayaran langsung ke kasir. Kamu tetap bisa memantau proses pesanan melalui halaman Pesanan.',
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 15),
              Text(
                'Kode Pesanan',
                style: GoogleFonts.poppins(
                  fontSize: 10,
                  color: AppColors.textSecondary,
                ),
              ),
              Text(
                orderCode,
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                    _openOrderPage(navigator);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: Text(
                    'Lihat Pesanan',
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: GoogleFonts.poppins(fontSize: 12),
        ),
        backgroundColor: AppColors.error,
      ),
    );
  }

  Widget _buildPaymentOption({
    required String value,
    required String title,
    required String subtitle,
    required IconData icon,
  }) {
    final selected = _paymentMethod == value;

    return InkWell(
      onTap: _isSubmitting
          ? null
          : () {
              setState(() {
                _paymentMethod = value;
              });
            },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected ? AppColors.backgroundSoft : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppColors.primary, size: 23),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: GoogleFonts.poppins(
                      fontSize: 10,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              selected
                  ? Icons.radio_button_checked
                  : Icons.radio_button_off,
              color: selected
                  ? AppColors.primary
                  : AppColors.textSecondary,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: GoogleFonts.poppins(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: AppColors.textPrimary,
      ),
    );
  }

  Widget _buildOrderItem(Map<String, dynamic> item) {
    final quantity = (item['quantity'] as num).toInt();
    final price = (item['price'] as num).toInt();

    final variant = item['variant']?.toString() ?? '';
    final note = item['note']?.toString().trim() ?? '';
    final imageUrl = _getImageUrl(item);

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildProductImage(imageUrl),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item['name']?.toString() ?? 'Menu',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '$quantity x ${formatRupiah(price)}',
                  style: GoogleFonts.poppins(
                    fontSize: 10,
                    color: AppColors.textSecondary,
                  ),
                ),
                if (variant.isNotEmpty)
                  Text(
                    'Varian: ${variant == 'cold' ? 'Dingin' : variant == 'hot' ? 'Panas' : variant}',
                    style: GoogleFonts.poppins(
                      fontSize: 10,
                      color: AppColors.textSecondary,
                    ),
                  ),
                if (note.isNotEmpty)
                  Text(
                    'Catatan: $note',
                    style: GoogleFonts.poppins(
                      fontSize: 10,
                      color: AppColors.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            formatRupiah(price * quantity),
            style: GoogleFonts.poppins(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: Text(
          'Checkout',
          style: GoogleFonts.poppins(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 19,
            color: AppColors.textPrimary,
          ),
        ),
      ),
      body: AnimatedBuilder(
        animation: _cart,
        builder: (context, child) {
          final items = _cart.items;

          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _sectionTitle('Informasi Pesanan'),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.backgroundSoft,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.table_restaurant_rounded,
                        color: AppColors.primary,
                        size: 25,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Nomor Meja',
                              style: GoogleFonts.poppins(
                                fontSize: 11,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            Text(
                              'Meja $_tableNumber',
                              style: GoogleFonts.poppins(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            if (TableService.tableNumber.trim().isEmpty)
                              Text(
                                'Nomor meja sementara untuk pengujian',
                                style: GoogleFonts.poppins(
                                  fontSize: 9,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.check_circle,
                        color: AppColors.success,
                        size: 20,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 26),
                _sectionTitle('Ringkasan Pesanan'),
                const SizedBox(height: 12),
                if (items.isEmpty)
                  Text(
                    'Keranjang kamu masih kosong.',
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  )
                else
                  ...items.map(_buildOrderItem),
                const Divider(
                  color: AppColors.border,
                  height: 25,
                ),
                _sectionTitle('Metode Pembayaran'),
                const SizedBox(height: 12),
                _buildPaymentOption(
                  value: 'qris',
                  title: 'QRIS',
                  subtitle: 'Bayar melalui halaman Midtrans',
                  icon: Icons.qr_code_2_rounded,
                ),
                const SizedBox(height: 10),
                _buildPaymentOption(
                  value: 'cash',
                  title: 'Tunai',
                  subtitle: 'Bayar langsung ke kasir',
                  icon: Icons.payments_outlined,
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.backgroundSoft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.info_outline_rounded,
                        color: AppColors.primary,
                        size: 17,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _paymentMethod == 'qris'
                              ? 'Selesaikan pembayaran melalui halaman Midtrans. Status pesanan akan diperbarui setelah pembayaran terkonfirmasi.'
                              : 'Silakan lakukan pembayaran langsung kepada kasir.',
                          style: GoogleFonts.poppins(
                            fontSize: 10,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 25),
                _sectionTitle('Total Pembayaran'),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Total Pesanan',
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    Text(
                      formatRupiah(_cart.totalPrice),
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 25),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _isSubmitting || items.isEmpty
                        ? null
                        : _createOrder,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      disabledBackgroundColor: Colors.grey.shade300,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: _isSubmitting
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            _pendingQrisOrderId != null &&
                                    _paymentMethod == 'qris'
                                ? 'Lanjutkan Pembayaran QRIS'
                                : 'Buat Pesanan',
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}