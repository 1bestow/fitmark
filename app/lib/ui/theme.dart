import 'package:flutter/material.dart';

/// 刻练 FitMark 设计系统 v3：语义化 Theme Token + 4 套纯色主题。
///
/// 说明：页面代码统一通过 [C] 取色（内部委托到当前 [AppPalette]），
/// 切换主题时只需更新 [themeNotifier]，不需要重建各页面的取色逻辑。
/// 预留 [AppPalette.id]/[name] 以及 [custom] 扩展字段，供后续纹理与个性化主题使用。
class AppPalette {
  final String id;
  final String name;
  final bool isDark;
  final bool isDefault;

  // 背景与层级
  final Color bg;
  final Color bg2;
  final Color card;
  final Color card2;
  final Color cardTop;
  final Color cardBottom;
  final Color cardEdge;
  final Color cardEdgeHi;
  final Color line;
  final Color lineSoft;

  // 前景
  final Color ink;
  final Color muted;
  final Color dim;

  // 强调与状态
  final Color accent;
  final Color accentDeep;
  final Color accentHi;
  final Color onAccent;
  final Color ok;
  final Color warn;
  final Color err;
  final Color blue;

  // 阴影 / 遮罩 / 环境光 / 噪点
  final Color shadow;
  final Color scrim;
  final Color glowA;
  final Color glowB;
  final Color dust;
  final double noiseOpacity;

  /// 预留：个性化主题扩展（本次不开放编辑）
  final Map<String, Object?> custom;

  const AppPalette({
    required this.id,
    required this.name,
    required this.bg,
    required this.bg2,
    required this.card,
    required this.card2,
    required this.cardTop,
    required this.cardBottom,
    required this.cardEdge,
    required this.cardEdgeHi,
    required this.line,
    required this.lineSoft,
    required this.ink,
    required this.muted,
    required this.dim,
    required this.accent,
    required this.accentDeep,
    required this.accentHi,
    required this.onAccent,
    required this.ok,
    required this.warn,
    required this.err,
    required this.blue,
    required this.shadow,
    required this.scrim,
    required this.glowA,
    required this.glowB,
    required this.dust,
    required this.noiseOpacity,
    this.isDark = true,
    this.isDefault = false,
    this.custom = const {},
  });
}

const _whiteOrange = AppPalette(
  id: 'whiteOrange',
  name: '白橙',
  isDark: false,
  isDefault: true,
  bg: Color(0xFFF7F3EA), // 米白底
  bg2: Color(0xFFF2ECE0), // 次级背景
  card: Color(0xFFFFFDF9),
  card2: Color(0xFFF2ECE0),
  cardTop: Color(0xFFFFFEFB),
  cardBottom: Color(0xFFFAF4EA),
  cardEdge: Color(0xFFE6DDD0),
  cardEdgeHi: Color(0x66FFFFFF),
  line: Color(0xFFE6DDD0),
  lineSoft: Color(0xFFEFE8DC),
  ink: Color(0xFF2B2623), // 墨黑
  muted: Color(0xFF6E645F),
  dim: Color(0xFF7C7169),
  accent: Color(0xFFD23918), // 洛神珠
  accentDeep: Color(0xFFB22F13),
  accentHi: Color(0xFFEA5514), // 黄丹
  onAccent: Color(0xFFFFFFFF),
  ok: Color(0xFF2F7D5B),
  warn: Color(0xFFB26A1B),
  err: Color(0xFFB83B32),
  blue: Color(0xFF5B7A99),
  shadow: Color(0x222B2623),
  scrim: Color(0x662B2623),
  glowA: Color(0xFFD23918),
  glowB: Color(0xFFE9B98F),
  dust: Color(0xFFC9A27A),
  noiseOpacity: 0.0,
);

const _blackOrange = AppPalette(
  id: 'blackOrange',
  name: '黑橙',
  bg: Color(0xFF0B0D10),
  bg2: Color(0xFF1A1E25),
  card: Color(0xFF141820),
  card2: Color(0xFF1A1E25),
  cardTop: Color(0xFF161B24),
  cardBottom: Color(0xFF10141B),
  cardEdge: Color(0xFF2A323F),
  cardEdgeHi: Color(0x22FFFFFF),
  line: Color(0xFF242A33),
  lineSoft: Color(0xFF1C2129),
  ink: Color(0xFFF2EDE4),
  muted: Color(0xFF8B92A0),
  dim: Color(0xFF6E7684),
  accent: Color(0xFFFF5A1F),
  accentDeep: Color(0xFFD9480F),
  accentHi: Color(0xFFFF8A52),
  onAccent: Color(0xFFFFFFFF),
  ok: Color(0xFF2FBF71),
  warn: Color(0xFFFFB020),
  err: Color(0xFFE5484D),
  blue: Color(0xFF9AA3B2),
  shadow: Color(0x57000000),
  scrim: Color(0x99000000),
  glowA: Color(0xFFFF5A1F),
  glowB: Color(0xFF4C6FA8),
  dust: Color(0xFF9DB4D6),
  noiseOpacity: 1.0,
);

const _blueOrange = AppPalette(
  id: 'blueOrange',
  name: '蓝橙',
  bg: Color(0xFF0B1D30),
  bg2: Color(0xFF163352),
  card: Color(0xFF10263D),
  card2: Color(0xFF163352),
  cardTop: Color(0xFF14304B),
  cardBottom: Color(0xFF0D2236),
  cardEdge: Color(0xFF2A4A6B),
  cardEdgeHi: Color(0x22FFFFFF),
  line: Color(0xFF23415F),
  lineSoft: Color(0xFF1B3552),
  ink: Color(0xFFF4F7FB),
  muted: Color(0xFFA9BDD3),
  dim: Color(0xFF7F97B0),
  accent: Color(0xFFEA5514),
  accentDeep: Color(0xFFC4460D),
  accentHi: Color(0xFFFFBA99),
  onAccent: Color(0xFFFFFFFF),
  ok: Color(0xFF3FB37E),
  warn: Color(0xFFE0A030),
  err: Color(0xFFE5645A),
  blue: Color(0xFF7FA6C9),
  shadow: Color(0x66000B18),
  scrim: Color(0xB3000A14),
  glowA: Color(0xFFEA5514),
  glowB: Color(0xFF2C5E8E),
  dust: Color(0xFFD9B36C),
  noiseOpacity: 1.0,
);

const _blackPurple = AppPalette(
  id: 'blackPurple',
  name: '鸢尾紫',
  bg: Color(0xFF0F0F12),
  bg2: Color(0xFF24232D),
  card: Color(0xFF1A1A20),
  card2: Color(0xFF24232D),
  cardTop: Color(0xFF1E1D26),
  cardBottom: Color(0xFF14141A),
  cardEdge: Color(0xFF34323F),
  cardEdgeHi: Color(0x22FFFFFF),
  line: Color(0xFF2E2C3A),
  lineSoft: Color(0xFF23222B),
  ink: Color(0xFFF5F3FA),
  muted: Color(0xFFA8A2B8),
  dim: Color(0xFF7E778F),
  accent: Color(0xFF917AD6),
  accentDeep: Color(0xFF6E58A8),
  accentHi: Color(0xFFB39DEE),
  onAccent: Color(0xFFFFFFFF),
  ok: Color(0xFF3FA67D),
  warn: Color(0xFFD9A23F),
  err: Color(0xFFE06370),
  blue: Color(0xFF8E86C8),
  shadow: Color(0x66000000),
  scrim: Color(0xB3000000),
  glowA: Color(0xFF6E58A8),
  glowB: Color(0xFF917AD6),
  dust: Color(0xFFB39DEE),
  noiseOpacity: 1.0,
);

final Map<String, AppPalette> palettes = {
  _whiteOrange.id: _whiteOrange,
  _blackOrange.id: _blackOrange,
  _blueOrange.id: _blueOrange,
  _blackPurple.id: _blackPurple,
};

/// 默认主题（白橙）
const String defaultThemeId = 'whiteOrange';

/// 全局主题 id（设置页切换时更新；app.init() 从存储恢复）
final ValueNotifier<String> themeNotifier = ValueNotifier<String>(defaultThemeId);

AppPalette get palette => palettes[themeNotifier.value] ?? _whiteOrange;

/// 当前主题 token 的便捷别名
AppPalette get P => palette;

/// 兼容旧名：页面仍使用 C.* 取色，内部委托给当前主题。
class C {
  static AppPalette get _p => palette;

  // 背景与层级
  static Color get bg => _p.bg;
  static Color get card => _p.card;
  static Color get card2 => _p.card2;
  static Color get line => _p.line;
  static Color get lineSoft => _p.lineSoft;

  // 多层次卡片表面
  static Color get cardTop => _p.cardTop;
  static Color get cardBottom => _p.cardBottom;
  static Color get cardEdge => _p.cardEdge;
  static Color get cardEdgeHi => _p.cardEdgeHi;

  // 前景
  static Color get ink => _p.ink;
  static Color get muted => _p.muted;
  static Color get dim => _p.dim;

  // 主色与状态
  static Color get accent => _p.accent;
  static Color get accentDeep => _p.accentDeep;
  static Color get accentHi => _p.accentHi;
  static Color get onAccent => _p.onAccent;
  static Color get orange => _p.accent;
  static Color get orangeDeep => _p.accentDeep;
  static Color get ok => _p.ok;
  static Color get warn => _p.warn;
  static Color get err => _p.err;

  // 兼容旧名
  static Color get amber => orange;
  static Color get amberLight => warn;
  static Color get amberDim => orange.withValues(alpha: 0.14);
  static Color get green => ok;
  static Color get rose => err;
  static Color get roseDim => err.withValues(alpha: 0.14);
  static Color get ember => orange;
  static Color get emberDim => orange.withValues(alpha: 0.14);
  static Color get orangeA12 => orange.withValues(alpha: 0.12);
  static Color get jade => ok;
  static Color get gold => warn;
  static Color get clay => err;
  static Color get blue => _p.blue;
  static Color get onEmber => _p.onAccent;

  // 阴影 / 遮罩 / 环境
  static Color get shadow => _p.shadow;
  static Color get scrim => _p.scrim;

  // 半径（与主题无关）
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
  final p = palette;
  final base = p.isDark ? ThemeData.dark(useMaterial3: true) : ThemeData.light(useMaterial3: true);
  final t = base.textTheme
      .apply(bodyColor: p.ink, displayColor: p.ink, fontFamily: fontFamily, fontFamilyFallback: fontFallback);
  return base.copyWith(
    brightness: p.isDark ? Brightness.dark : Brightness.light,
    scaffoldBackgroundColor: p.bg,
    colorScheme: base.colorScheme.copyWith(
      brightness: p.isDark ? Brightness.dark : Brightness.light,
      primary: p.accent,
      onPrimary: p.onAccent,
      surface: p.card,
      onSurface: p.ink,
      error: p.err,
    ),
    textTheme: t,
    dividerColor: p.line,
    iconTheme: IconThemeData(color: p.muted),
    splashFactory: InkSparkle.splashFactory,
    snackBarTheme: SnackBarThemeData(
      backgroundColor: p.card2,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      contentTextStyle: fs(13, color: p.ink),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: p.card,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: fs(16, w: FontWeight.w700, color: p.ink),
      contentTextStyle: fs(13, color: p.ink, h: 1.5),
    ),
    datePickerTheme: DatePickerThemeData(
      backgroundColor: p.card,
      headerBackgroundColor: p.card2,
      surfaceTintColor: Colors.transparent,
    ),
    inputDecorationTheme: InputDecorationTheme(
      hintStyle: TextStyle(color: p.dim),
      labelStyle: TextStyle(color: p.muted),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? p.accent : p.muted),
      trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? p.accent.withValues(alpha: 0.25) : p.line),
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
