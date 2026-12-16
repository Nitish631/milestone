import 'package:flutter/material.dart';
import 'package:milestone/screens/home.dart';
import 'package:milestone/screens/summary.dart';
import 'package:milestone/screens/stone.dart';
import 'package:milestone/screens/goals.dart';
import 'package:milestone/screens/settings.dart';
import 'package:google_fonts/google_fonts.dart';

class MainPage extends StatefulWidget {
  const MainPage({super.key});

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  late PageController pageController;
  final GlobalKey<HomeState> homeKey = GlobalKey<HomeState>();

  int currentIndex = 0;

late final List<Widget> screens = [
  Home(key: homeKey),
  const Summary(),
  const StonePage(),
  const Goals(),
  const Settings(),
];

  @override
  void initState() {
    super.initState();

    pageController = PageController(viewportFraction: 1.0, initialPage: 0);
  }

void changePage(int index) {
  if (index == currentIndex) return;

  if (index == 0 && currentIndex == 2) {
    homeKey.currentState?.refreshHome();
  }

  pageController.animateToPage(
    index,
    duration: const Duration(milliseconds: 200),
    curve: Curves.easeInOut,
  );
}

  Widget _navItem(IconData unselectedIcon, IconData selectedIcon, int index) {
    bool isSelected = currentIndex == index;

    return GestureDetector(
      onTap: () {
        changePage(index);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected
              ? Colors.tealAccent.withOpacity(0.18)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(15),
        ),
        child: Icon(
          isSelected ? selectedIcon : unselectedIcon,
          size: 27,
          color: isSelected ? Colors.tealAccent : Colors.white70,
        ),
      ),
    );
  }

  @override
  void dispose() {
    pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 12, 10, 10),

      body: Column(
        children: [
          Container(
            height: 110,
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            decoration: BoxDecoration(
              color: const Color.fromARGB(255, 0, 0, 0),
            ),
            alignment: Alignment.bottomLeft,
            child: Container(
              height: 60,
              width: 250,
              alignment: Alignment.centerLeft,
              child: Text(
                'MILESTONE',
                style: GoogleFonts.quicksand(
                  color: Colors.white,
                  fontSize: 35,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2,
                ),
              ),
            ),
          ),

          Expanded(
            child: PageView.builder(
              controller: pageController,
              itemCount: screens.length,

              onPageChanged: (index) {
                setState(() {
                  currentIndex = index;
                });
              },

              itemBuilder: (context, index) {
                return AnimatedBuilder(
                  animation: pageController,

                  builder: (context, child) {
                    double page = currentIndex.toDouble();

                    if (pageController.hasClients &&
                        pageController.position.hasContentDimensions) {
                      page = pageController.page ?? currentIndex.toDouble();
                    }

                    final difference = (page - index).abs();

                    final scale = (1 - difference * 0.3).clamp(0.3, 1.0);

                    return Center(
                      child: Transform.scale(scale: scale, child: child),
                    );
                  },

                  child: screens[index],
                );
              },
            ),
          ),
        ],
      ),

      bottomNavigationBar: Container(
        height: 75,
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 15),
        decoration: const BoxDecoration(color: Colors.black),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _navItem(Icons.home_outlined, Icons.home, 0),
            _navItem(Icons.bar_chart_outlined, Icons.bar_chart, 1),
            _navItem(Icons.diamond_outlined, Icons.diamond, 2),
            _navItem(Icons.flag_outlined, Icons.flag, 3),
            _navItem(Icons.settings_outlined, Icons.settings, 4),
          ],
        ),
      ),
    );
  }
}
