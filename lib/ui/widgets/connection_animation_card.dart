import 'package:flutter/material.dart';

import '../../models/drive_status.dart';
import '../../theme/app_theme.dart';

class ConnectionAnimationCard extends StatefulWidget {
  const ConnectionAnimationCard({
    super.key,
    required this.stage,
    required this.progress,
    required this.detail,
    required this.tenantLabel,
    required this.driveLetter,
    required this.isManualFlow,
    this.onCancel,
  });

  final ConnectionStage stage;
  final double progress;
  final String detail;
  final String tenantLabel;
  final String driveLetter;
  final bool isManualFlow;
  final VoidCallback? onCancel;

  @override
  State<ConnectionAnimationCard> createState() =>
      _ConnectionAnimationCardState();
}

class _ConnectionAnimationCardState extends State<ConnectionAnimationCard>
    with TickerProviderStateMixin {
  late final AnimationController _flowController;
  late final AnimationController _progressController;
  late final AnimationController _burstController;
  double _animatedProgress = 0.0;
  double _startProgress = 0.0;

  @override
  void initState() {
    super.initState();
    _flowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat();

    _progressController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    )..addListener(() {
        setState(() {
          _animatedProgress = _startProgress +
              (widget.progress - _startProgress) *
                  Curves.easeOutCubic.transform(_progressController.value);
        });
      });

    _burstController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );

    _animatedProgress = widget.progress;
    if (widget.stage == ConnectionStage.completed) {
      _burstController.forward();
    }
  }

  @override
  void didUpdateWidget(covariant ConnectionAnimationCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if ((oldWidget.progress - widget.progress).abs() > 0.001) {
      _startProgress = _animatedProgress;
      _progressController.forward(from: 0);
    }
    if (oldWidget.stage != ConnectionStage.completed &&
        widget.stage == ConnectionStage.completed) {
      _burstController.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _flowController.dispose();
    _progressController.dispose();
    _burstController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final visible = widget.stage != ConnectionStage.idle;
    final isCompleted = widget.stage == ConnectionStage.completed;
    final isFailed = widget.stage == ConnectionStage.failed;

    final accent = isCompleted
        ? AppColors.connected
        : isFailed
            ? AppColors.error
            : AppColors.accent;

    return AnimatedSize(
      duration: const Duration(milliseconds: 380),
      curve: Curves.easeOutCubic,
      child: visible
          ? Container(
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppColors.primary.withValues(alpha: 0.48),
                    AppColors.surface,
                    AppColors.surfaceElevated,
                  ],
                ),
                border: Border.all(
                  color: accent.withValues(alpha: 0.50),
                  width: 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.25),
                    blurRadius: 18,
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        isCompleted
                            ? Icons.check_circle_rounded
                            : isFailed
                                ? Icons.error_outline_rounded
                                : Icons.bolt_rounded,
                        size: 16,
                        color: accent,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          widget.stage.title,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      Text(
                        '${(_animatedProgress * 100).round()}%',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: accent,
                        ),
                      ),
                      if (widget.stage.isActive && widget.onCancel != null) ...[
                        const SizedBox(width: 6),
                        InkWell(
                          onTap: widget.onCancel,
                          borderRadius: BorderRadius.circular(6),
                          child: const Padding(
                            padding: EdgeInsets.all(3),
                            child: Icon(
                              Icons.close_rounded,
                              size: 15,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 240),
                    child: Align(
                      key: ValueKey(widget.detail),
                      alignment: Alignment.centerLeft,
                      child: Text(
                        widget.detail,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 11.5,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 92,
                    width: double.infinity,
                    child: AnimatedBuilder(
                      animation: Listenable.merge([
                        _flowController,
                        _burstController,
                      ]),
                      builder: (context, _) {
                        return CustomPaint(
                          painter: _CompactPipelinePainter(
                            flowPhase: _flowController.value,
                            progress: _animatedProgress,
                            burstPhase: _burstController.value,
                            stage: widget.stage,
                            accent: accent,
                            tenantLabel: widget.tenantLabel,
                            driveLetter: widget.driveLetter,
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 8),
                  _CompactStepDots(stage: widget.stage, accent: accent),
                ],
              ),
            )
          : const SizedBox.shrink(),
    );
  }
}

class _CompactStepDots extends StatelessWidget {
  const _CompactStepDots({required this.stage, required this.accent});

  final ConnectionStage stage;
  final Color accent;

  static const _steps = [
    (1, 'Prep'),
    (2, 'Auth'),
    (4, 'Session'),
    (5, 'Drive'),
    (7, 'Ready'),
  ];

  @override
  Widget build(BuildContext context) {
    final currentIdx = stage.stepIndex;
    final isFailed = stage == ConnectionStage.failed;

    return Row(
      children: _steps.asMap().entries.map((entry) {
        final i = entry.key;
        final (threshold, label) = entry.value;
        final done = !isFailed && currentIdx >= threshold;
        final active = !isFailed &&
            currentIdx >= threshold &&
            (i == _steps.length - 1 || currentIdx < _steps[i + 1].$1);

        return Expanded(
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Container(
                      height: 2,
                      color: i == 0
                          ? Colors.transparent
                          : (done ? accent : AppColors.border),
                    ),
                  ),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 260),
                    width: active ? 10 : 8,
                    height: active ? 10 : 8,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: done ? accent : AppColors.bg,
                      border: Border.all(
                        color: done ? accent : AppColors.border,
                        width: 1.5,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Container(
                      height: 2,
                      color: i == _steps.length - 1
                          ? Colors.transparent
                          : (currentIdx >= _steps[i + 1].$1 && !isFailed
                              ? accent
                              : AppColors.border),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: active || done ? FontWeight.w600 : FontWeight.w400,
                  color: active || done
                      ? AppColors.textPrimary
                      : AppColors.textMuted,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

class _CompactPipelinePainter extends CustomPainter {
  _CompactPipelinePainter({
    required this.flowPhase,
    required this.progress,
    required this.burstPhase,
    required this.stage,
    required this.accent,
    required this.tenantLabel,
    required this.driveLetter,
  });

  final double flowPhase;
  final double progress;
  final double burstPhase;
  final ConnectionStage stage;
  final Color accent;
  final String tenantLabel;
  final String driveLetter;

  @override
  void paint(Canvas canvas, Size size) {
    final left = Offset(38, size.height * 0.42);
    final mid = Offset(size.width * 0.5, size.height * 0.42);
    final right = Offset(size.width - 38, size.height * 0.42);

    final isCompleted = stage == ConnectionStage.completed;
    final isFailed = stage == ConnectionStage.failed;

    final seg1 = Path()
      ..moveTo(left.dx + 22, left.dy)
      ..cubicTo(
        left.dx + (mid.dx - left.dx) * 0.5,
        left.dy - 18,
        mid.dx - (mid.dx - left.dx) * 0.5,
        mid.dy + 18,
        mid.dx - 19,
        mid.dy,
      );
    final seg2 = Path()
      ..moveTo(mid.dx + 19, mid.dy)
      ..cubicTo(
        mid.dx + (right.dx - mid.dx) * 0.5,
        mid.dy - 18,
        right.dx - (right.dx - mid.dx) * 0.5,
        right.dy + 18,
        right.dx - 22,
        right.dy,
      );

    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..color = AppColors.border;
    canvas.drawPath(seg1, trackPaint);
    canvas.drawPath(seg2, trackPaint);

    final p1 = (progress / 0.55).clamp(0.0, 1.0);
    final p2 = ((progress - 0.50) / 0.45).clamp(0.0, 1.0);
    _drawGlowPath(canvas, seg1, p1, accent);
    _drawGlowPath(canvas, seg2, p2, accent);

    if (stage.isActive) {
      _drawPackets(canvas, seg1, flowPhase, accent);
      if (progress >= 0.40) {
        _drawPackets(canvas, seg2, (flowPhase + 0.35) % 1.0, accent);
      }
    }

    final activeNode = progress < 0.45
        ? left
        : progress < 0.78
            ? mid
            : right;
    if (stage.isActive) {
      for (var i = 0; i < 2; i++) {
        final phase = (flowPhase + i * 0.5) % 1.0;
        canvas.drawCircle(
          activeNode,
          22 + phase * 18,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.8
            ..color = accent.withValues(alpha: (1.0 - phase) * 0.45),
        );
      }
    }

    if (isCompleted && burstPhase > 0) {
      canvas.drawCircle(
        right,
        22 + burstPhase * 24,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5 * (1.0 - burstPhase)
          ..color = AppColors.connected.withValues(alpha: (1.0 - burstPhase) * 0.7),
      );
    }

    _drawNode(canvas, left, 21, accent, glow: progress > 0.02);
    _drawCloudGlyph(canvas, left, accent);

    final midActive = progress >= 0.25;
    _drawNode(
      canvas,
      mid,
      18,
      midActive ? accent : AppColors.border,
      glow: midActive && !isFailed,
    );
    _drawShieldGlyph(canvas, mid, midActive ? accent : AppColors.textMuted);

    final rightActive = progress >= 0.78 || isCompleted;
    final rightColor = isCompleted
        ? AppColors.connected
        : isFailed
            ? AppColors.error
            : (rightActive ? accent : AppColors.border);
    _drawNode(canvas, right, 21, rightColor, glow: rightActive);
    if (isCompleted) {
      _drawCheckGlyph(canvas, right, AppColors.connected);
    } else {
      _drawDriveGlyph(
        canvas,
        right,
        rightActive ? accent : AppColors.textMuted,
      );
    }

    _paintCaption(
      canvas,
      Offset(left.dx, size.height - 10),
      tenantLabel,
      AppColors.textSecondary,
    );
    _paintCaption(
      canvas,
      Offset(mid.dx, size.height - 10),
      'M365 Auth',
      midActive ? AppColors.textPrimary : AppColors.textMuted,
    );
    _paintCaption(
      canvas,
      Offset(right.dx, size.height - 10),
      driveLetter,
      rightActive ? AppColors.textPrimary : AppColors.textMuted,
    );
  }

  void _drawGlowPath(Canvas canvas, Path path, double fraction, Color color) {
    if (fraction <= 0) return;
    for (final metric in path.computeMetrics()) {
      final sub = metric.extractPath(0, metric.length * fraction);
      canvas.drawPath(
        sub,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5
          ..strokeCap = StrokeCap.round
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.5)
          ..color = color.withValues(alpha: 0.35),
      );
      canvas.drawPath(
        sub,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round
          ..color = color,
      );
    }
  }

  void _drawPackets(Canvas canvas, Path path, double phase, Color color) {
    for (final metric in path.computeMetrics()) {
      for (var p = 0; p < 2; p++) {
        final t = (phase + p * 0.5) % 1.0;
        final tangent = metric.getTangentForOffset(metric.length * t);
        if (tangent == null) continue;
        canvas.drawCircle(
          tangent.position,
          4.5,
          Paint()
            ..color = color.withValues(alpha: 0.4)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5),
        );
        canvas.drawCircle(
          tangent.position,
          2.5,
          Paint()..color = Colors.white,
        );
      }
    }
  }

  void _drawNode(
    Canvas canvas,
    Offset center,
    double radius,
    Color borderColor, {
    required bool glow,
  }) {
    if (glow) {
      canvas.drawCircle(
        center,
        radius + 3,
        Paint()
          ..color = borderColor.withValues(alpha: 0.25)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
    }
    canvas.drawCircle(center, radius, Paint()..color = AppColors.surfaceElevated);
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..color = borderColor,
    );
  }

  void _drawCloudGlyph(Canvas canvas, Offset c, Color color) {
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final path = Path()
      ..moveTo(c.dx - 8, c.dy + 5)
      ..lineTo(c.dx + 7, c.dy + 5)
      ..arcToPoint(
        Offset(c.dx + 6, c.dy - 3),
        radius: const Radius.circular(4.5),
        clockwise: false,
      )
      ..arcToPoint(
        Offset(c.dx - 4, c.dy - 5),
        radius: const Radius.circular(6),
        clockwise: false,
      )
      ..arcToPoint(
        Offset(c.dx - 8, c.dy + 5),
        radius: const Radius.circular(4.5),
        clockwise: false,
      );
    canvas.drawPath(path, p);
  }

  void _drawShieldGlyph(Canvas canvas, Offset c, Color color) {
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final path = Path()
      ..moveTo(c.dx, c.dy - 8)
      ..lineTo(c.dx + 6, c.dy - 5)
      ..lineTo(c.dx + 6, c.dy + 1)
      ..quadraticBezierTo(c.dx + 6, c.dy + 6, c.dx, c.dy + 8.5)
      ..quadraticBezierTo(c.dx - 6, c.dy + 6, c.dx - 6, c.dy + 1)
      ..lineTo(c.dx - 6, c.dy - 5)
      ..close();
    canvas.drawPath(path, p);
  }

  void _drawDriveGlyph(Canvas canvas, Offset c, Color color) {
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8;

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: c, width: 18, height: 12),
        const Radius.circular(3),
      ),
      p,
    );
    canvas.drawCircle(Offset(c.dx + 5, c.dy + 1.5), 1.4, Paint()..color = color);
  }

  void _drawCheckGlyph(Canvas canvas, Offset c, Color color) {
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final path = Path()
      ..moveTo(c.dx - 6, c.dy + 1)
      ..lineTo(c.dx - 1, c.dy + 6)
      ..lineTo(c.dx + 7, c.dy - 5);
    canvas.drawPath(path, p);
  }

  void _paintCaption(Canvas canvas, Offset center, String text, Color color) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: 10.5,
          fontWeight: FontWeight.w500,
          fontFamily: 'Segoe UI',
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
      ellipsis: '...',
    )..layout(maxWidth: 92);
    tp.paint(canvas, Offset(center.dx - tp.width / 2, center.dy - tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant _CompactPipelinePainter oldDelegate) {
    return oldDelegate.flowPhase != flowPhase ||
        oldDelegate.progress != progress ||
        oldDelegate.burstPhase != burstPhase ||
        oldDelegate.stage != stage ||
        oldDelegate.accent != accent;
  }
}
