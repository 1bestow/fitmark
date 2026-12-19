import 'package:flutter/material.dart';

/// 刻练 KELIAN 设计系统 v2（依据《刻练-标志使用规范》与三份设计系统稿）
/// 墨黑 #0B0D10 / 刻痕橙 #FF5A1F / 纸白 #F2EDE4 / 辅助灰 #8B92A0
class C {
  // 背景与层级
  static const bg = Color(0xFF0B0D10); // ink 墨黑
  static const card = Color(0xFF141820); // ink2 卡片
  static const card2 = Color(0xFF1A1E25); // ink3 浮起
  static const line = Color(0xFF242A33); // 分隔线
  static const lineSoft = Color(0xFF1C2129); // 更弱的分隔

  // 多层次卡片表面（Ambient Intelligence：上亮下暗的深灰渐变 + 边缘亮线）
  static const cardTop = Color(0xFF161B24);
  static const cardBottom = Color(0xFF10141B);
  static const cardEdge = Color(0xFF2A323F);
  static const cardEdgeHi = Color(0x22FFFFFF);

  // 前景
  static const ink = Color(0xFFF2EDE4); // paper 纸白
  static const muted = Color(0xFF8B92A0); // 辅助灰
  static const dim = Color(0xFF6E7684); // 更暗说明

  // 主色与状态
  static const orange = Color(0xFFFF5A1F);
  static const orangeDeep = Color(0xFFD9480F);
  static const ok = Color(0xFF2FBF71);
  static const warn = Color(0xFFFFB020);
  static const err = Color(0xFFE5484D);

  // 兼容旧名（页面仍在使用，语义已按新规范重定）
  static const amber = orange;
  static const amberLight = warn;
  static const amberDim = Color(0x24FF5A1F); // 橙 14% 底
  static const green = ok;
  static const rose = err;
  static const roseDim = Color(0x24E5484D);
  static const ember = orange;
  static const emberDim = Color(0x24FF5A1F);
  static const orangeA12 = Color(0x1FFF5A1F); // 橙 12% 底
  static const jade = ok;
  static const gold = warn;
  static const clay = err;
  static const blue = Color(0xFF9AA3B2); // 第三宏量：中性灰蓝，不作强调
  static const onEmber = Colors.white;

  // 半径
  static const rCard = 16.0;
  static const rBtn = 12.0;
  static const rChip = 999.0;
  static const rBar = 18.0;
}

/// 动效：进场统一 cubic-bezier(.22,.9,.28,1)；微交互 120ms / 入场 320ms / 转场 460ms / 品牌 2000ms
class M {
  static const ease = Cubic(0.22, 0.9, 0.28, 1);
  static const exit = Curves.easeIn;
  static const loop = Curves.easeInOut;
  static const dMicro = Duration(milliseconds: 120);
  static const dEnter = Duration(milliseconds: 320);
  static const dPage = Duration(milliseconds: 460);
  static const dBrand = Duration(milliseconds: 2000);
}

const fontFamily = 'NotoSansSC';
const fontFallback = ['Microsoft YaHei UI', 'Microsoft YaHei', 'Segoe UI'];

ThemeData buildTheme() {
  final base = ThemeData.dark(useMaterial3: true);
  final t = base.textTheme
      .apply(bodyColor: C.ink, displayColor: C.ink, fontFamily: fontFamily, fontFamilyFallback: fontFallback);
  return base.copyWith(
    scaffoldBackgroundColor: C.bg,
    colorScheme: base.colorScheme.copyWith(primary: C.orange, surface: C.card),
    textTheme: t,
    dividerColor: C.line,
    splashFactory: InkSparkle.splashFactory,
    snackBarTheme: SnackBarThemeData(
      backgroundColor: C.card2,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      contentTextStyle: fs(13, color: C.ink),
    ),
    datePickerTheme: DatePickerThemeData(
      backgroundColor: C.card,
      headerBackgroundColor: C.card2,
      surfaceTintColor: Colors.transparent,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? C.orange : C.muted),
      trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? C.orange.withValues(alpha: 0.25) : C.line),
    ),
  );
}

TextStyle fs(double size, {FontWeight w = FontWeight.w500, double h = 1.25, Color? color, double ls = 0}) =>
    TextStyle(
      fontSize: size,
      fontWeight: w,
      height: h,
      color: color ?? C.ink,
      letterSpacing: ls,
      decoration: TextDecoration.none,
      fontFamily: fontFamily,
      fontFamilyFallback: fontFallback,
    );

/// 数字：等宽字形、字距收紧，用于大号读数
TextStyle num(double size, {Color? color, FontWeight w = FontWeight.w800}) => TextStyle(
      fontSize: size,
      fontWeight: w,
      color: color ?? C.ink,
      height: 1.02,
      letterSpacing: -size * 0.02,
      fontFamily: fontFamily,
      fontFamilyFallback: fontFallback,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

/// 小标签：11px / 字距 2 / 辅助灰（设计系统 h2 的写法）
TextStyle caps(double size, {Color? color, double ls = 2.4}) =>
    fs(size, w: FontWeight.w600, color: color ?? C.dim, ls: ls);
