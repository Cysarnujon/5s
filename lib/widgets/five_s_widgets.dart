import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/audit_models.dart';

class AppColors {
  static const bg = Color(0xFF0A0F1E);
  static const surface = Color(0xFF11192E);
  static const card = Color(0xFF16213A);
  static const border = Color(0xFF263554);
  static const green = Color(0xFF1DB954);
  static const blue = Color(0xFF1D84F2);
  static const purple = Color(0xFF7B2CBF);
  static const yellow = Color(0xFFFBC02D);
  static const red = Color(0xFFE53935);
  static const textMuted = Color(0xFF94A3B8);
}

class FiveSRingLogo extends StatelessWidget {
  final double size;
  const FiveSRingLogo({super.key, this.size = 64});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size(size, size),
            painter: _FiveSRingPainter(),
          ),
          Text(
            '5S',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: size * 0.34,
            ),
          ),
        ],
      ),
    );
  }
}

class _FiveSRingPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final colors = [
      AppColors.red,
      AppColors.yellow,
      const Color(0xFF00C49A),
      AppColors.blue,
      AppColors.purple,
    ];
    final stroke = size.width * 0.11;
    final rect = Rect.fromCircle(
      center: Offset(size.width / 2, size.height / 2),
      radius: (size.width - stroke) / 2,
    );
    const gap = 0.14;
    final sweep = (2 * math.pi / colors.length) - gap;

    for (var i = 0; i < colors.length; i++) {
      final paint = Paint()
        ..color = colors[i]
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round;
      final start = -math.pi / 2 + i * (sweep + gap);
      canvas.drawArc(rect, start, sweep, false, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class ComplianceGauge extends StatelessWidget {
  final double percent;
  final double size;
  const ComplianceGauge({super.key, required this.percent, this.size = 160});

  @override
  Widget build(BuildContext context) {
    final color = percent >= 85
        ? AppColors.green
        : (percent >= 65 ? AppColors.yellow : AppColors.red);
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size(size, size),
            painter: _GaugePainter(percent: percent / 100.0, color: color),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${percent.round()}%',
                style: const TextStyle(
                  fontSize: 38,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const Text(
                'Conformidade',
                style: TextStyle(color: AppColors.textMuted, fontSize: 13),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _GaugePainter extends CustomPainter {
  final double percent;
  final Color color;
  _GaugePainter({required this.percent, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.10;
    final rect = Rect.fromCircle(
      center: Offset(size.width / 2, size.height / 2),
      radius: (size.width - stroke) / 2,
    );
    final bgPaint = Paint()
      ..color = AppColors.border
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    final fgPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(rect, 0, 2 * math.pi, false, bgPaint);
    canvas.drawArc(
      rect,
      -math.pi / 2,
      2 * math.pi * percent.clamp(0.0, 1.0),
      false,
      fgPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _GaugePainter oldDelegate) =>
      oldDelegate.percent != percent || oldDelegate.color != color;
}

class EvolutionChart extends StatelessWidget {
  final List<AuditRecord> audits;
  const EvolutionChart({super.key, required this.audits});

  @override
  Widget build(BuildContext context) {
    final ordered = audits.reversed.take(8).toList();
    if (ordered.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Realize auditorias para visualizar o gráfico de evolução.',
            style: TextStyle(color: AppColors.textMuted),
          ),
        ),
      );
    }
    return Column(
      children: [
        SizedBox(
          height: 150,
          width: double.infinity,
          child: CustomPaint(
            painter: _EvolutionPainter(
              values: ordered.map((e) => e.overallPercent).toList(),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: ordered
              .map(
                (a) => Text(
                  '${a.createdAt.day}/${a.createdAt.month}',
                  style: const TextStyle(
                      color: AppColors.textMuted, fontSize: 11),
                ),
              )
              .toList(),
        ),
      ],
    );
  }
}

class _EvolutionPainter extends CustomPainter {
  final List<double> values;
  _EvolutionPainter({required this.values});

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    final gridPaint = Paint()
      ..color = AppColors.border
      ..strokeWidth = 1;

    for (var i = 0; i <= 4; i++) {
      final y = size.height * (i / 4);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final linePaint = Paint()
      ..color = AppColors.green
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;

    final dotPaint = Paint()..color = AppColors.green;
    final path = Path();

    for (var i = 0; i < values.length; i++) {
      final x = values.length == 1
          ? size.width / 2
          : (i / (values.length - 1)) * (size.width - 24) + 12;
      final y = size.height - ((values[i].clamp(0, 100) / 100) * size.height);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
      canvas.drawCircle(Offset(x, y), 5, dotPaint);
    }
    if (values.length > 1) {
      canvas.drawPath(path, linePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _EvolutionPainter oldDelegate) => true;
}
