import 'package:flutter/material.dart';
import 'state.dart';
import 'ui/shell.dart';
import 'ui/splash.dart';
import 'ui/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await app.init();
  runApp(const FitApp());
}

class FitApp extends StatelessWidget {
  const FitApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: themeNotifier,
      builder: (context, _, __) => MaterialApp(
        title: '刻练 FitMark',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: const _Boot(),
      ),
    );
  }
}

/// 启动动画 → 主界面，用淡出衔接
class _Boot extends StatefulWidget {
  const _Boot();

  @override
  State<_Boot> createState() => _BootState();
}

class _BootState extends State<_Boot> {
  bool _ready = false;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 420),
      switchInCurve: M.ease,
      switchOutCurve: Curves.easeIn,
      child: _ready ? const Shell(key: ValueKey('shell')) : SplashScreen(key: const ValueKey('splash'), onDone: () => setState(() => _ready = true)),
    );
  }
}
