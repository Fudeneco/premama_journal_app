import 'package:flutter/material.dart';
import 'dart:async';
import 'calendar_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    // 3秒後にメイン画面に遷移
    Timer(const Duration(seconds: 3), () {
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (context) => const CalendarScreen(),
          ),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Container(
        width: double.infinity,
        height: double.infinity,
        color: Colors.white,
        child: Center(
          child: Image.asset(
            'assets/images/splash.png',
            fit: BoxFit.contain, // 画像全体を表示（切れない、アスペクト比を保つ）
            errorBuilder: (context, error, stackTrace) {
            // 画像が読み込めない場合のフォールバック
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.restaurant_menu,
                    size: 100,
                    color: const Color(0xFFFC4A7F),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'プレママごはん日記',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFFFC4A7F),
                    ),
                  ),
                ],
              ),
            );
          },
          ),
        ),
      ),
    );
  }
}

