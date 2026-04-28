import 'package:flutter/material.dart';
import 'body.dart';
import 'navbar.dart';
class MainScaffold extends StatefulWidget {
  const MainScaffold({super.key});

  @override
  State<MainScaffold> createState() => _MainScaffoldState();
}

class _MainScaffoldState extends State<MainScaffold> {
  int currentIndex = 0;

  void onTap(int index) {
    setState(() {
      currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Body(index: currentIndex),
      bottomNavigationBar: Navbar(
        currentIndex: currentIndex,
        onTap: onTap,
      ),
    );
  }
}