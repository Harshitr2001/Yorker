import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:yorker/screens/splash.dart';
import 'package:yorker/theme.dart';

void main() {
  runApp(const ProviderScope(child: MyApp()));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Yorker',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      // Every screen has a dark top edge, with or without an app bar.
      builder: (_, child) => AnnotatedRegion(
        value: SystemUiOverlayStyle.light,
        child: child!,
      ),
      home: const SplashScreen(),
    );
  }
}
