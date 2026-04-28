import 'package:flutter/material.dart';
import '../pages/home_page.dart';
import '../pages/history_page.dart';
import '../pages/profile_page.dart';

class Body extends StatelessWidget {
  final int index;

  const Body({super.key, required this.index});

  @override
  Widget build(BuildContext context) {
    final pages = [
        const HomePage(),
        const HistoryPage(),
        const ProfilePage(),
    ];

    return pages[index];
  }
}