import 'dart:math' as math;

/// A user-made icon shape: a polygon or star with optionally rounded corners.
/// Pure Dart, so the same points can be used by Flutter and sent to Android.
class CustomShape {
  const CustomShape({
    this.sides = 5,
    this.roundness = 0.5,
    this.depth = 0.2,
    this.rotation = 0,
  });

  /// Number of outer corners, 3 to 12.
  final int sides;

  /// 0 is sharp corners, 1 is as round as the edges allow.
  final double roundness;

  /// 0 is a plain polygon; higher values pull in between corners to make a star.
  final double depth;

  /// Degrees clockwise.
  final double rotation;

  static const maxDepth = 0.5;

  CustomShape copyWith({
    int? sides,
    double? roundness,
    double? depth,
    double? rotation,
  }) => CustomShape(
    sides: sides ?? this.sides,
    roundness: roundness ?? this.roundness,
    depth: depth ?? this.depth,
    rotation: rotation ?? this.rotation,
  );

  /// Outline as x,y pairs in a 0..1 box, scaled to fill it and centred.
  List<double> points() {
    final count = depth > 0.01 ? sides * 2 : sides;
    final xs = <double>[];
    final ys = <double>[];
    for (var i = 0; i < count; i++) {
      final a =
          -math.pi / 2 + rotation * math.pi / 180 + i * 2 * math.pi / count;
      final r = depth > 0.01 && i.isOdd ? 1 - depth : 1.0;
      xs.add(r * math.cos(a));
      ys.add(r * math.sin(a));
    }

    // Replace each corner with a short curve.
    const steps = 8;
    final cut = roundness * 0.5;
    final px = <double>[];
    final py = <double>[];
    for (var i = 0; i < count; i++) {
      final p = (i + count - 1) % count;
      final n = (i + 1) % count;
      final ax = xs[i] + (xs[p] - xs[i]) * cut;
      final ay = ys[i] + (ys[p] - ys[i]) * cut;
      final bx = xs[i] + (xs[n] - xs[i]) * cut;
      final by = ys[i] + (ys[n] - ys[i]) * cut;
      for (var s = 0; s <= steps; s++) {
        final t = s / steps;
        final u = 1 - t;
        px.add(u * u * ax + 2 * u * t * xs[i] + t * t * bx);
        py.add(u * u * ay + 2 * u * t * ys[i] + t * t * by);
      }
    }

    final minX = px.reduce(math.min), maxX = px.reduce(math.max);
    final minY = py.reduce(math.min), maxY = py.reduce(math.max);
    final scale = 1 / math.max(maxX - minX, maxY - minY);
    return [
      for (var i = 0; i < px.length; i++) ...[
        (0.5 + (px[i] - (minX + maxX) / 2) * scale).clamp(0.0, 1.0),
        (0.5 + (py[i] - (minY + maxY) / 2) * scale).clamp(0.0, 1.0),
      ],
    ];
  }

  String encode() => '$sides,$roundness,$depth,$rotation';

  /// Bad or missing values fall back to the defaults (backups are untrusted).
  static CustomShape decode(String? raw) {
    final v = _numbers(raw, 4);
    if (v == null) return const CustomShape();
    return CustomShape(
      sides: v[0].round().clamp(3, 12),
      roundness: v[1].clamp(0.0, 1.0),
      depth: v[2].clamp(0.0, maxDepth),
      rotation: v[3].clamp(0.0, 180.0),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is CustomShape &&
      other.sides == sides &&
      other.roundness == roundness &&
      other.depth == depth &&
      other.rotation == rotation;

  @override
  int get hashCode => Object.hash(sides, roundness, depth, rotation);
}

/// A user-made hold animation. Each movement is a strength from 0 (off) to 1.
class CustomHold {
  const CustomHold({
    this.swing = 0.5,
    this.wiggle = 0,
    this.pulse = 0.4,
    this.bounce = 0,
    this.tilt = 0,
    this.periodMs = 900,
  });

  final double swing;
  final double wiggle;
  final double pulse;
  final double bounce;
  final double tilt;

  /// Length of one loop. Lower is faster.
  final int periodMs;

  static const minPeriodMs = 300;
  static const maxPeriodMs = 2000;

  CustomHold copyWith({
    double? swing,
    double? wiggle,
    double? pulse,
    double? bounce,
    double? tilt,
    int? periodMs,
  }) => CustomHold(
    swing: swing ?? this.swing,
    wiggle: wiggle ?? this.wiggle,
    pulse: pulse ?? this.pulse,
    bounce: bounce ?? this.bounce,
    tilt: tilt ?? this.tilt,
    periodMs: periodMs ?? this.periodMs,
  );

  String encode() => '$swing,$wiggle,$pulse,$bounce,$tilt,$periodMs';

  static CustomHold decode(String? raw) {
    final v = _numbers(raw, 6);
    if (v == null) return const CustomHold();
    double unit(double x) => x.clamp(0.0, 1.0);
    return CustomHold(
      swing: unit(v[0]),
      wiggle: unit(v[1]),
      pulse: unit(v[2]),
      bounce: unit(v[3]),
      tilt: unit(v[4]),
      periodMs: v[5].round().clamp(minPeriodMs, maxPeriodMs),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is CustomHold && other.encode() == encode();

  @override
  int get hashCode => encode().hashCode;
}

List<double>? _numbers(String? raw, int count) {
  final parts = raw?.split(',');
  if (parts == null || parts.length != count) return null;
  final out = <double>[];
  for (final p in parts) {
    final n = double.tryParse(p);
    if (n == null || !n.isFinite) return null;
    out.add(n);
  }
  return out;
}
