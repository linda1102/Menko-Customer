import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../config/app_colors.dart';
import '../services/api.dart';
import '../services/customer_order_service.dart';
import '../widgets/customer_bottom_nav.dart';

class CustomerOrderPage extends StatefulWidget {
  const CustomerOrderPage({super.key});

  @override
  State<CustomerOrderPage> createState() => _CustomerOrderPageState();
}

class _CustomerOrderPageState extends State<CustomerOrderPage> {
  List<Map<String, dynamic>> _orders = [];
  bool _isLoading = true;
  bool _isRefreshing = false;
  String? _errorMessage;

  Timer? _refreshTimer;
  bool _isFetchingOrders = false;

  @override
  void initState() {
    super.initState();
    _loadOrders();

    _refreshTimer = Timer.periodic(
      const Duration(seconds: 5),
      (_) => _loadOrders(silent: true),
    );
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadOrders({bool silent = false}) async {
    if (!mounted || _isFetchingOrders) return;

    _isFetchingOrders = true;

    if (!silent) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final orderCodes =
          await CustomerOrderService.getOrderCodes();

      final List<Map<String, dynamic>> loadedOrders = [];

      for (final code in orderCodes) {
        try {
          final encodedCode = Uri.encodeComponent(code);

          final response = await ApiService.get(
            '/orders/track/$encodedCode',
          );

          final data = response['data'];

          if (data is Map) {
            loadedOrders.add(
              Map<String, dynamic>.from(data),
            );
          }
        } catch (_) {
          // Pesanan lain tetap ditampilkan jika satu kode gagal diambil.
        }
      }

      if (!mounted) return;

      setState(() {
        _orders = loadedOrders;
        _isLoading = false;
        _isRefreshing = false;
        _errorMessage = null;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _isRefreshing = false;
        _errorMessage = e
            .toString()
            .replaceFirst('Exception: ', '');
      });
    } finally {
      _isFetchingOrders = false;
    }
  }

  Future<void> _refreshOrders() async {
    if (_isRefreshing || _isFetchingOrders) return;

    setState(() => _isRefreshing = true);
    await _loadOrders(silent: true);
  }

  String _formatRupiah(dynamic value) {
    final amount = value is num
        ? value.toInt()
        : int.tryParse(value.toString()) ?? 0;

    final formatted = amount.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => '.',
    );

    return 'Rp$formatted';
  }

  String _orderStatusLabel(
    String status,
    String paymentMethod,
    String paymentStatus,
  ) {
    switch (status.toLowerCase()) {
      case 'pending':
        if (paymentStatus == 'paid') {
          return 'Menunggu Konfirmasi';
        }

        if (paymentMethod == 'cash') {
          return 'Menunggu Pembayaran Tunai';
        }

        return 'Menunggu Pembayaran';

      case 'confirmed':
        return 'Pesanan Dikonfirmasi';

      case 'preparing':
        return 'Sedang Disiapkan';

      case 'ready':
        return 'Siap Diambil';

      case 'completed':
        return 'Selesai';

      case 'cancelled':
        return 'Dibatalkan';

      default:
        return 'Status Tidak Diketahui';
    }
  }

  String _paymentStatusLabel(
    String paymentStatus,
    String paymentMethod,
  ) {
    switch (paymentStatus.toLowerCase()) {
      case 'paid':
        return 'Pembayaran Berhasil';
      case 'failed':
        return 'Pembayaran Gagal';
      default:
        return paymentMethod == 'cash'
            ? 'Belum Dibayar - Tunai'
            : 'Menunggu Pembayaran';
    }
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
        return AppColors.success;
      case 'cancelled':
        return AppColors.error;
      case 'ready':
        return Colors.green.shade700;
      case 'preparing':
        return Colors.orange.shade700;
      case 'confirmed':
        return AppColors.primary;
      default:
        return Colors.orange.shade700;
    }
  }

  Color _paymentColor(String status) {
    switch (status.toLowerCase()) {
      case 'paid':
        return AppColors.success;
      case 'failed':
        return AppColors.error;
      default:
        return Colors.orange.shade700;
    }
  }

  int _statusStep(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return 0;
      case 'confirmed':
        return 1;
      case 'preparing':
        return 2;
      case 'ready':
        return 3;
      case 'completed':
        return 4;
      default:
        return -1;
    }
  }

  Widget _buildStatusProgress(String status) {
    if (status.toLowerCase() == 'cancelled') {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.error.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.cancel_outlined,
              color: AppColors.error,
              size: 19,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Pesanan ini telah dibatalkan.',
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  color: AppColors.error,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final currentStep = _statusStep(status);

    const steps = [
      'Menunggu',
      'Dikonfirmasi',
      'Disiapkan',
      'Siap Diambil',
      'Selesai',
    ];

    return Column(
      children: List.generate(steps.length, (index) {
        final isDone = currentStep >= index;
        final isCurrent = currentStep == index;

        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(
            children: [
              Container(
                width: 23,
                height: 23,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isDone
                      ? AppColors.primary
                      : AppColors.backgroundSoft,
                  border: Border.all(
                    color: isDone
                        ? AppColors.primary
                        : AppColors.border,
                  ),
                ),
                child: Icon(
                  isDone
                      ? Icons.check_rounded
                      : Icons.circle_outlined,
                  size: 14,
                  color: isDone
                      ? Colors.white
                      : AppColors.textSecondary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  steps[index],
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    fontWeight: isCurrent
                        ? FontWeight.w700
                        : FontWeight.w500,
                    color: isDone
                        ? AppColors.textPrimary
                        : AppColors.textSecondary,
                  ),
                ),
              ),
              if (isCurrent)
                Text(
                  'Saat ini',
                  style: GoogleFonts.poppins(
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
            ],
          ),
        );
      }),
    );
  }

  Widget _buildProductItem(Map<String, dynamic> item) {
    final quantity = item['quantity'] is num
        ? (item['quantity'] as num).toInt()
        : int.tryParse(item['quantity'].toString()) ?? 0;

    final subtotal = item['subtotal'] ?? 0;
    final variant = item['variant']?.toString() ?? '';
    final note = item['note']?.toString().trim() ?? '';
    final imageUrl = item['imageUrl']?.toString() ?? '';

    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(9),
            child: Container(
              width: 58,
              height: 58,
              color: AppColors.backgroundSoft,
              child: imageUrl.isNotEmpty
                  ? Image.network(
                      imageUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) {
                        return const Icon(
                          Icons.restaurant_rounded,
                          color: AppColors.primary,
                        );
                      },
                    )
                  : const Icon(
                      Icons.restaurant_rounded,
                      color: AppColors.primary,
                    ),
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item['productName']?.toString() ?? 'Menu',
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '$quantity x ${_formatRupiah(item['unitPrice'] ?? 0)}',
                  style: GoogleFonts.poppins(
                    fontSize: 10,
                    color: AppColors.textSecondary,
                  ),
                ),
                if (variant.isNotEmpty)
                  Text(
                    'Varian: ${variant == 'cold' ? 'Dingin' : variant == 'hot' ? 'Panas' : variant}',
                    style: GoogleFonts.poppins(
                      fontSize: 9,
                      color: AppColors.textSecondary,
                    ),
                  ),
                if (note.isNotEmpty)
                  Text(
                    'Catatan: $note',
                    style: GoogleFonts.poppins(
                      fontSize: 9,
                      color: AppColors.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            _formatRupiah(subtotal),
            style: GoogleFonts.poppins(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderCard(Map<String, dynamic> order) {
    final orderCode = order['orderCode']?.toString() ?? '-';
    final status = order['status']?.toString() ?? 'pending';

    final transaction = order['transaction'] is Map
        ? Map<String, dynamic>.from(order['transaction'])
        : <String, dynamic>{};

    final paymentMethod =
        transaction['paymentMethod']?.toString() ?? 'qris';
    final paymentStatus =
        transaction['paymentStatus']?.toString() ?? 'pending';

    final items = order['items'] is List
        ? (order['items'] as List)
            .whereType<Map>()
            .map((item) => Map<String, dynamic>.from(item))
            .toList()
        : <Map<String, dynamic>>[];

    final statusColor = _statusColor(status);
    final paymentColor = _paymentColor(paymentStatus);

    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(
          dividerColor: Colors.transparent,
        ),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(
            horizontal: 15,
            vertical: 7,
          ),
          childrenPadding: const EdgeInsets.fromLTRB(
            15,
            0,
            15,
            16,
          ),
          initiallyExpanded: false,
          title: Text(
            orderCode,
            style: GoogleFonts.poppins(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 7),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Meja ${order['tableNumber'] ?? '-'}',
                  style: GoogleFonts.poppins(
                    fontSize: 10,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 7),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _buildStatusChip(
                      _orderStatusLabel(
                        status,
                        paymentMethod,
                        paymentStatus,
                      ),
                      statusColor,
                    ),
                    _buildStatusChip(
                      _paymentStatusLabel(
                        paymentStatus,
                        paymentMethod,
                      ),
                      paymentColor,
                    ),
                  ],
                ),
              ],
            ),
          ),
          children: [
            const Divider(height: 20),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Detail Pesanan',
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            const SizedBox(height: 13),
            if (items.isEmpty)
              Text(
                'Detail produk tidak tersedia.',
                style: GoogleFonts.poppins(
                  fontSize: 10,
                  color: AppColors.textSecondary,
                ),
              )
            else
              ...items.map(_buildProductItem),
            const Divider(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Metode Pembayaran',
                  style: GoogleFonts.poppins(
                    fontSize: 10,
                    color: AppColors.textSecondary,
                  ),
                ),
                Text(
                  paymentMethod == 'cash' ? 'Tunai' : 'QRIS',
                  style: GoogleFonts.poppins(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Total Pembayaran',
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  _formatRupiah(order['totalAmount'] ?? 0),
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
            const Divider(height: 25),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Proses Pesanan',
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            const SizedBox(height: 14),
            _buildStatusProgress(status),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusChip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 9,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        label,
        style: GoogleFonts.poppins(
          fontSize: 9,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 35),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.receipt_long_rounded,
              size: 65,
              color: Colors.grey.shade300,
            ),
            const SizedBox(height: 15),
            Text(
              'Belum Ada Pesanan',
              style: GoogleFonts.poppins(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Pesanan yang kamu buat akan muncul di halaman ini.',
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: 11,
                color: AppColors.textSecondary,
                height: 1.6,
              ),
            ),
          ],
        ),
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
          'Pesanan Saya',
          style: GoogleFonts.poppins(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        actions: [
          IconButton(
            onPressed: _isRefreshing ? null : _refreshOrders,
            icon: _isRefreshing
                ? const SizedBox(
                    width: 19,
                    height: 19,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.primary,
                    ),
                  )
                : const Icon(
                    Icons.refresh_rounded,
                    color: AppColors.primary,
                  ),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(
                color: AppColors.primary,
              ),
            )
          : _errorMessage != null && _orders.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(25),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.wifi_off_rounded,
                          size: 45,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _errorMessage!,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.poppins(fontSize: 11),
                        ),
                        const SizedBox(height: 12),
                        TextButton(
                          onPressed: _refreshOrders,
                          child: const Text('Coba Lagi'),
                        ),
                      ],
                    ),
                  ),
                )
              : _orders.isEmpty
                  ? _buildEmptyState()
                  : RefreshIndicator(
                      color: AppColors.primary,
                      onRefresh: _refreshOrders,
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(
                          16,
                          18,
                          16,
                          25,
                        ),
                        children: [
                          Text(
                            'Pantau perkembangan pesanan kamu di sini.',
                            style: GoogleFonts.poppins(
                              fontSize: 11,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 15),
                          ..._orders.map(_buildOrderCard),
                        ],
                      ),
                    ),
      bottomNavigationBar: CustomerBottomNav(
        currentIndex: 3,
        onTap: (_) {},
      ),
    );
  }
}