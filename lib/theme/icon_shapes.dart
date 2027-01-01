import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:launch_r/models/custom_style.dart';
import 'package:launch_r/models/launcher_models.dart';
import 'package:launch_r/services/launcher_channel.dart';

/// Returns the outline used to clip icons.
Path iconShapePath(IconShape shape, Size size) {
  final rect = Offset.zero & size;
  final w = size.width;
  switch (shape) {
    case IconShape.circle:
      return Path()..addOval(rect);
    case IconShape.hexagon:
      return _hexagonPath(size);
    case IconShape.teardrop:
      final big = Radius.circular(w / 2);
      return Path()..addRRect(
        RRect.fromRectAndCorners(
          rect,
          topLeft: big,
          topRight: big,
          bottomLeft: big,
          bottomRight: Radius.circular(w * 0.12),
        ),
      );
    case IconShape.system:
      return SystemIconMask.pathFor(size) ?? _squirclePath(size);
    case IconShape.squircle:
      return _squirclePath(size);
    case IconShape.custom:
      return pathFromPoints(CustomShapeMask.points, size);
  }
}

/// Builds a closed path from x,y pairs in a 0..1 box.
Path pathFromPoints(List<double> pts, Size size) {
  final path = Path()..moveTo(pts[0] * size.width, pts[1] * size.height);
  for (var i = 2; i + 1 < pts.length; i += 2) {
    path.lineTo(pts[i] * size.width, pts[i + 1] * size.height);
  }
  return path..close();
}

/// The saved custom shape, kept here so any widget can clip to it.
class CustomShapeMask {
  CustomShapeMask._();

  static List<double> points = const CustomShape().points();
  static double areaRatio = _area(points);

  static void set(CustomShape shape) {
    points = shape.points();
    areaRatio = _area(points);
  }

  static double _area(List<double> p) {
    var twice = 0.0;
    for (var i = 0; i + 1 < p.length; i += 2) {
      final j = (i + 2) % p.length;
      twice += p[i] * p[j + 1] - p[j] * p[i + 1];
    }
    return (twice / 2).abs();
  }
}

Path _squirclePath(Size size) {
  const n = 4.6;
  const steps = 160;
  final rx = size.width / 2;
  final ry = size.height / 2;
  final path = Path();
  for (var i = 0; i <= steps; i++) {
    final t = 2 * math.pi * i / steps;
    final c = math.cos(t);
    final s = math.sin(t);
    final x = rx + rx * c.sign * math.pow(c.abs(), 2 / n).toDouble();
    final y = ry + ry * s.sign * math.pow(s.abs(), 2 / n).toDouble();
    if (i == 0) {
      path.moveTo(x, y);
    } else {
      path.lineTo(x, y);
    }
  }
  return path..close();
}

/// The device's own icon shape, fetched from Android.
class SystemIconMask {
  SystemIconMask._();

  static List<Offset>? _points;
  static bool _tried = false;

  static bool get available => _points != null;

  static double areaRatio = 1.0;

  static Future<void> ensureLoaded() async {
    if (_points != null || _tried) return;
    _tried = true;
    final raw = await LauncherChannel.instance.getSystemIconMask();
    if (raw == null) return;
    final pts = <Offset>[
      for (var i = 0; i + 1 < raw.length; i += 2) Offset(raw[i], raw[i + 1]),
    ];
    var twice = 0.0;
    for (var i = 0; i < pts.length; i++) {
      final a = pts[i];
      final b = pts[(i + 1) % pts.length];
      twice += a.dx * b.dy - b.dx * a.dy;
    }
    areaRatio = (twice / 2).abs().clamp(0.0, 1.0).toDouble();
    _points = pts;
  }

  static Path? pathFor(Size size) {
    final pts = _points;
    if (pts == null) return null;
    final path = Path();
    for (var i = 0; i < pts.length; i++) {
      final x = pts[i].dx * size.width;
      final y = pts[i].dy * size.height;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    return path..close();
  }
}

double iconShapeFit(IconShape shape) => switch (shape) {
  IconShape.circle || IconShape.teardrop => 0.82,
  IconShape.system => SystemIconMask.areaRatio < 0.85 ? 0.82 : 1.0,
  // Smaller shapes need smaller contents so folder icons aren't cut off.
  IconShape.custom =>
    CustomShapeMask.areaRatio < 0.5
        ? 0.66
        : (CustomShapeMask.areaRatio < 0.85 ? 0.82 : 1.0),
  _ => 1.0,
};

class IconShapeClipper extends CustomClipper<Path> {
  const IconShapeClipper(this.shape);
  final IconShape shape;

  @override
  Path getClip(Size size) => iconShapePath(shape, size);

  @override
  // The custom shape can change while the enum stays the same.
  bool shouldReclip(IconShapeClipper old) =>
      old.shape != shape || shape == IconShape.custom;
}

Path _hexagonPath(Size size) {
  const corner = 0.28;
  final cx = size.width / 2;
  final cy = size.height / 2;
  final r = math.min(cx, cy);
  final pts = [
    for (var i = 0; i < 6; i++)
      Offset(
        cx + r * math.cos(-math.pi / 2 + i * math.pi / 3),
        cy + r * math.sin(-math.pi / 2 + i * math.pi / 3),
      ),
  ];
  final path = Path();
  for (var i = 0; i < 6; i++) {
    final prev = pts[(i + 5) % 6];
    final cur = pts[i];
    final next = pts[(i + 1) % 6];
    final a = Offset.lerp(cur, prev, corner)!;
    final b = Offset.lerp(cur, next, corner)!;
    if (i == 0) {
      path.moveTo(a.dx, a.dy);
    } else {
      path.lineTo(a.dx, a.dy);
    }
    path.quadraticBezierTo(cur.dx, cur.dy, b.dx, b.dy);
  }
  return path..close();
}
