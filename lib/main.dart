import 'package:flutter/material.dart';

import 'pages/customer_home_page.dart';
import 'services/table_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  // Membaca nomor meja dari parameter URL QR Code
  TableService.initialize();

  runApp(const CustomerApp());
}

class CustomerApp extends StatelessWidget {
  const CustomerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Menko Noodle House',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: Colors.white,
        fontFamily: 'Roboto',
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF7B263A),
        ),
      ),
      home: const CustomerHomePage(),
    );
  }
}