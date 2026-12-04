import 'package:flutter/material.dart';

/// 终末地风格开屏板：信号黄竖条 + 逐行字标 + 扫描进度。
///
/// 与 boot_page.dart 的 Qt 复刻完全独立：这里只有一条线性进度轴，
/// 所有几何按传入尺寸等比缩放（竖屏 393 设计网格）。
class EndfieldBootPlate extends StatefulWidget {
  const EndfieldBootPlate({
    required this.onDone,
    this.ink = const Color(0xFFE9E6DC),
    this.duration = const Duration(milliseconds: 2200),
    super.key,
  });

  final VoidCallback onDone;
  final Color ink;
  final Duration duration;

  @override
  State<EndfieldBootPlate> createState() => _EndfieldBootPlateState();
}

class _EndfieldBootPlateState extends State<EndfieldBootPlate>
    with SingleTickerProviderStateMixin {
  late final AnimationController _progress = AnimationController(
    vsync: this,
    duration: widget.duration,
  )..addStatusListener((AnimationStatus status) {
      if (status == AnimationStatus.completed) {
        widget.onDone();
      }
    });

  @override
  void initState() {
    super.initState();
    _progress.forward();
  }

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xFF0E1512),
      child: AnimatedBuilder(
        animation: _progress,
        builder: (BuildContext context, Widget? child) {
          return CustomPaint(
            painter: _PlatePainter(progress: _progress.value, ink: widget.ink),
            child: const SizedBox.expand(),
          );
        },
      ),
    );
  }
}

class _PlatePainter extends CustomPainter {
  _PlatePainter({required this.progress, required this.ink});

  final double progress;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    // 阶段 A 只画竖条，用来验证「文件挂上了、真机能显示」。
    final double unit = size.width / 393;
    canvas.drawRect(
      Rect.fromLTWH(0, 0, 28 * unit, size.height),
      Paint()..color = const Color(0xFFFFF500),
    );
  }

  @override
  bool shouldRepaint(_PlatePainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.ink != ink;
}
