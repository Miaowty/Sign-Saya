import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../providers/progress_controller.dart';
import 'home/home_screen.dart';
import 'learn/learn_categories_screen.dart';
import 'practice/practice_home_screen.dart';
import 'dictionary/dictionary_screen.dart';
import 'profile/profile_screen.dart';
import 'camera_test/camera_test_screen.dart';

class MainNavigationScreen extends StatefulWidget {
  final ProgressController progressController;

  const MainNavigationScreen({
    super.key,
    required this.progressController,
  });

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 0;

  void _onTabTapped(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      HomeScreen(
        progressController: widget.progressController,
        onNavigateTab: _onTabTapped,
      ),
      LearnCategoriesScreen(
        progressController: widget.progressController,
      ),
      PracticeHomeScreen(
        progressController: widget.progressController,
      ),
      DictionaryScreen(
        progressController: widget.progressController,
      ),
      ProfileScreen(
        progressController: widget.progressController,
      ),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: screens,
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: AppColors.cardBorder, width: 1)),
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: _onTabTapped,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home_rounded),
              label: 'Home',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.menu_book_outlined),
              activeIcon: Icon(Icons.menu_book_rounded),
              label: 'Learn',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.psychology_outlined),
              activeIcon: Icon(Icons.psychology_rounded),
              label: 'Practice',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.search_rounded),
              activeIcon: Icon(Icons.manage_search_rounded),
              label: 'Dictionary',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_outline_rounded),
              activeIcon: Icon(Icons.person_rounded),
              label: 'Profile',
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => CameraTestScreen(
                progressController: widget.progressController,
              ),
            ),
          );
        },
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        tooltip: 'Live Camera Test',
        elevation: 4,
        child: const Icon(Icons.camera_alt_rounded, size: 26),
      ),
    );
  }
}

