/// 终末地风格开屏板（视觉原型见 `预览/boot-prototype.html`）。
///
/// 时间轴照搬原型三段：填充 1750ms（easeOutCubic）→ 横扫 520ms → 整板淡出 620ms，
/// 合计 2890ms 后回调 [EndfieldBootPlate.onDone]。
///
/// 几何全部按 393×850 设计网格等比缩放。竖屏舞台宽恒 1080
/// （lib/ui/layout/portrait_bands.dart:15），所以 `s = 实际宽 / 393`，
/// 原型里的 px 数值乘 s 即可 —— 不写死任何物理像素，换屏自动等比。
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';

// ---------------- 配色 ----------------
//
// basic_app.dart 在开屏期间也要铺一层同色底（HUD 舞台不含上下安全区，
// 深色板只盖内容区时状态栏/导航栏会露出米白窗口底色）。两边必须同源。

/// 板底。原型 `--plate: #121110`。
const Color kEndfieldPlateBackground = Color(0xFF121110);

/// 主文字。原型 `--ink: #f5f5f0`。
const Color kEndfieldInk = Color(0xFFF5F5F0);

/// 次级说明。原型 `--dim: #8a8d88`。
const Color kEndfieldDim = Color(0xFF8A8D88);

/// 三级说明。原型 `--faint: #6a6d64`。
const Color kEndfieldFaint = Color(0xFF6A6D64);

/// 强调色。原型信号黄 `#FFF500`（另有琥珀 `#C79B39` 备选）。
const Color kEndfieldAccent = Color(0xFFFFF500);

/// 底部元信息，几乎融进底色。原型 `#3d403b`。
const Color kEndfieldFoot = Color(0xFF3D403B);

/// 原型设计网格宽。所有 px 常量都写在这个基准上。
const double kEndfieldDesignWidth = 393;

/// 开屏字体家族。
///
/// `EndfieldDisplay` 在 pubspec.yaml 的 `fonts:` 段注册，指向
/// Assets/fonts/ArchivoBlack-Regular.ttf（SIL OFL 1.1，Arial Black 的开源等价物）。
///
/// 不能继承主 HUD 的 `RhineMiSans`——那套 OTF 的真实字形是衬线。
/// 也不能依赖系统族名（`Roboto` / `sans-serif`）：国产 ROM 普遍删掉 Roboto，
/// 按族名精确匹配失败后会 fallback 到 Noto Serif，开屏大字就变回衬线体。
const String _kPlateFontFamily = 'EndfieldDisplay';

// 时间轴（毫秒），与原型 script 里的 DUR / WIPE_MS / EXIT_MS 一一对应。
const double _kFillMs = 1750;
const double _kWipeMs = 520;
const double _kFadeMs = 620;
const double _kTotalMs = _kFillMs + _kWipeMs + _kFadeMs;

/// 开屏板。
class EndfieldBootPlate extends StatefulWidget {
  const EndfieldBootPlate({
    required this.onDone,
    this.accent = kEndfieldAccent,
    super.key,
  });

  /// 淡出结束、可以交割给主界面时回调。**只会被调一次**。
  final VoidCallback onDone;

  /// 强调色（信号黄 / 琥珀）。
  final Color accent;

  @override
  State<EndfieldBootPlate> createState() => _EndfieldBootPlateState();
}

class _EndfieldBootPlateState extends State<EndfieldBootPlate>
    with SingleTickerProviderStateMixin {
  late final AnimationController _timeline = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: _kTotalMs.toInt()),
  )..addStatusListener((AnimationStatus status) {
      if (status == AnimationStatus.completed) {
        widget.onDone();
      }
    });

  @override
  void initState() {
    super.initState();
    _timeline.forward();
  }

  @override
  void dispose() {
    _timeline.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // 字体必须显式钉死，不能继承。
    //
    // 主 HUD 的 DefaultTextStyle 指向 `RhineMiSans`（Assets/fonts/RhineMiSans-*.otf），
    // 那套 OTF 的实际字形是**衬线体**（项目 HUD 的档案感设定）。开屏原型用的是
    // Arial Black 那类超粗无衬线，继承过来会变成衬线，和定稿稿完全不是一回事。
    // Roboto 是 Flutter 在 Android 上的内置家族，一定命中，不会落到 serif。
    return DefaultTextStyle(
      style: const TextStyle(
        fontFamily: _kPlateFontFamily,
        color: kEndfieldInk,
        decoration: TextDecoration.none,
      ),
      child: ColoredBox(
        color: kEndfieldPlateBackground,
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints box) {
          final double width = box.maxWidth.isFinite ? box.maxWidth : 393;
          final double height = box.maxHeight.isFinite ? box.maxHeight : 850;
          final double s = width / kEndfieldDesignWidth;
          return AnimatedBuilder(
            animation: _timeline,
            builder: (BuildContext context, Widget? _) {
              final double elapsed = _timeline.value * _kTotalMs;
              // 填充进度：原型 `p = 1 - (1 - raw)^3`，即 easeOutCubic。
              final double fill = Curves.easeOutCubic.transform(
                (elapsed / _kFillMs).clamp(0.0, 1.0),
              );
              final double wipe = Curves.easeOutCubic.transform(
                ((elapsed - _kFillMs) / _kWipeMs).clamp(0.0, 1.0),
              );
              // 淡出只在横扫结束后开始，两段不重叠（原型 flourish 的 fadeElapsed > 0）。
              final double fadeStart = _kFillMs + _kWipeMs;
              final double fade = elapsed <= fadeStart
                  ? 1
                  : 1 - ((elapsed - fadeStart) / _kFadeMs).clamp(0.0, 1.0);
              return Opacity(
                opacity: fade,
                child: _PlateBody(
                  width: width,
                  height: height,
                  s: s,
                  fill: fill,
                  wipe: wipe,
                  accent: widget.accent,
                ),
              );
            },
          );
          },
        ),
      ),
    );
  }
}

/// 板面本体：纹理 / 轨道 / 填充 / 读数组 / 字标 / 元信息 / 收尾横扫。
class _PlateBody extends StatelessWidget {
  const _PlateBody({
    required this.width,
    required this.height,
    required this.s,
    required this.fill,
    required this.wipe,
    required this.accent,
  });

  final double width;
  final double height;
  final double s;
  final double fill;
  final double wipe;
  final Color accent;

  /// 轨道：原型 `left:20 width:8`。
  static const double _railLeft = 20;
  static const double _railWidth = 8;

  @override
  Widget build(BuildContext context) {
    // 填充末端（原型 `h = p * H`）。
    final double filled = (fill * height).clamp(0.0, height);
    // 读数组跟在填充末端，但不能越过底边（原型 `min(h, H - mh - 22)`）。
    const double meterHeight = 70;
    final double meterTop = math
        .min(filled, height - meterHeight * s - 22 * s)
        .clamp(0.0, height);

    return Stack(
      children: <Widget>[
        Positioned.fill(child: CustomPaint(painter: _GrainPainter(s: s))),
        Positioned(
          left: _railLeft * s,
          top: 0,
          bottom: 0,
          width: _railWidth * s,
          child: ColoredBox(color: accent.withValues(alpha: 0.10)),
        ),
        Positioned(
          left: _railLeft * s,
          top: 0,
          width: _railWidth * s,
          height: filled,
          child: ColoredBox(color: accent),
        ),
        Positioned(
          right: 12 * s,
          top: meterTop,
          child: _Meter(s: s, fill: fill, accent: accent),
        ),
        Positioned(
          left: 46 * s,
          top: 96 * s,
          child: _Brand(s: s, accent: accent),
        ),
        Positioned(
          left: 46 * s,
          bottom: 28 * s,
          child: Text(
            'RL-004 · ARCHIVE UNIT · v0.799.325',
            style: TextStyle(
              color: kEndfieldFoot,
              fontSize: 9 * s,
              letterSpacing: 1.62 * s,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        // 收尾横扫：从黄轨右缘一路扫到右边界，然后整板淡出。
        if (wipe > 0)
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            width: 28 * s + wipe * (width - 28 * s),
            child: ColoredBox(color: accent),
          ),
      ],
    );
  }
}

/// 读数组：竖条刻度 + 百分比 + 状态文案，整体右对齐贴在填充末端。
class _Meter extends StatelessWidget {
  const _Meter({required this.s, required this.fill, required this.accent});

  final double s;
  final double fill;
  final Color accent;

  String get _status {
    if (fill < 0.32) {
      return 'Connecting…';
    }
    if (fill < 0.90) {
      return 'Updating…';
    }
    return 'Ready';
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(width: 4 * s, height: 15 * s, color: accent),
        SizedBox(height: 8 * s),
        Text(
          '${(fill * 100).round()}',
          style: TextStyle(
            color: accent,
            fontSize: 26 * s,
            fontWeight: FontWeight.w700,
            height: 1,
            letterSpacing: -0.26 * s,
            // 等宽数字：百分比跳动时右边界不抖（原型 font-variant-numeric: tabular-nums）。
            fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
          ),
        ),
        SizedBox(height: 8 * s),
        Text(
          _status,
          style: TextStyle(
            color: const Color(0xFF666666),
            fontSize: 9 * s,
            letterSpacing: 0.09 * s,
          ),
        ),
      ],
    );
  }
}

/// 字标块：END / FIELD 两行大字 + 明细三行 + 方块矩阵 + tag。
class _Brand extends StatelessWidget {
  const _Brand({required this.s, required this.accent});

  final double s;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        // 大字左沿比整块略外扩（原型 margin-left:-.055em），
        // 让 E / F 的竖笔和下方明细文字对齐。
        Transform.translate(
          offset: Offset(-2.53 * s, 0),
          child: Text(
            'END',
            style: TextStyle(
              color: kEndfieldInk,
              fontSize: 46 * s,
              fontWeight: FontWeight.w900,
              height: 0.80,
              letterSpacing: 0.46 * s,
            ),
          ),
        ),
        Transform.translate(
          offset: Offset(-2.53 * s, 0),
          child: Text(
            'FIELD',
            style: TextStyle(
              color: kEndfieldInk,
              fontSize: 46 * s,
              fontWeight: FontWeight.w900,
              height: 0.80,
              letterSpacing: 0.46 * s,
            ),
          ),
        ),
        SizedBox(height: 52.9 * s),
        Stack(
          clipBehavior: Clip.none,
          children: <Widget>[
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  'AUDIO ARCHIVE SYSTEM',
                  style: TextStyle(
                    color: kEndfieldDim,
                    fontSize: 9 * s,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 1.08 * s,
                  ),
                ),
                SizedBox(height: 4.4 * s),
                Text(
                  'RHINE LAB / BOOT SEQUENCE',
                  style: TextStyle(
                    color: kEndfieldFaint,
                    fontSize: 8 * s,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0.8 * s,
                  ),
                ),
                SizedBox(height: 19.3 * s),
                _Squares(s: s, accent: accent),
                SizedBox(height: 46 * s),
                Text(
                  'INDEX / COLLECTION / ARCHIVE',
                  style: TextStyle(
                    color: kEndfieldInk,
                    fontSize: 10 * s,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0.6 * s,
                  ),
                ),
              ],
            ),
            Positioned(
              left: -12 * s,
              top: 1 * s,
              child: CustomPaint(
                size: Size(5.5 * s, 11 * s),
                painter: _ChevronPainter(color: accent),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// 方块矩阵：6 列 × 2 行，第一行亮 3 格、第二行亮 2 格（原型 `.squares`）。
class _Squares extends StatelessWidget {
  const _Squares({required this.s, required this.accent});

  final double s;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    const Color off = Color(0xFF2E302D);
    Widget row(int lit) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: List<Widget>.generate(6, (int index) {
          return Container(
            width: 5.29 * s,
            height: 2.3 * s,
            margin: EdgeInsets.only(right: index == 5 ? 0 : 1.84 * s),
            color: index < lit ? accent : off,
          );
        }),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        row(3),
        SizedBox(height: 1.84 * s),
        row(2),
      ],
    );
  }
}

/// 纸纹：横线 1px/4px、竖线 1px/120px，整体 55% 不透明度（原型 `.tex`）。
/// 几乎看不见，但能压掉大面积平色的塑料感。
class _GrainPainter extends CustomPainter {
  const _GrainPainter({required this.s});

  final double s;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint horizontal = Paint()
      ..color = Colors.white.withValues(alpha: 0.014 * 0.55);
    final double step = 4 * s;
    for (double y = 0; y < size.height; y += step) {
      canvas.drawRect(Rect.fromLTWH(0, y, size.width, s), horizontal);
    }
    final Paint vertical = Paint()
      ..color = Colors.white.withValues(alpha: 0.010 * 0.55);
    final double pitch = 120 * s;
    for (double x = 0; x < size.width; x += pitch) {
      canvas.drawRect(Rect.fromLTWH(x, 0, s, size.height), vertical);
    }
  }

  @override
  bool shouldRepaint(_GrainPainter oldDelegate) => oldDelegate.s != s;
}

/// 明细块左侧的双 V 标记（原型 `.chev` 用两条旋转 45° 的 L 形边框拼成）。
class _ChevronPainter extends CustomPainter {
  const _ChevronPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.235
      ..strokeCap = StrokeCap.square
      ..strokeJoin = StrokeJoin.miter;
    final double half = size.height * 0.19;
    for (int index = 0; index < 2; index++) {
      final double top = index * size.height * 0.38;
      final Path path = Path()
        ..moveTo(0, top)
        ..lineTo(size.width / 2, top + half)
        ..lineTo(size.width, top);
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(_ChevronPainter oldDelegate) => oldDelegate.color != color;
}
