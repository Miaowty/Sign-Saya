import 'package:sign_saya/ml/hand_tracker.dart';

/// Wrist at the origin and middle MCP (index 9) at (0, 1, 0), so the
/// wrist-to-middle-MCP scale used by the normalizer is exactly 1.
List<Landmark3D> openPalm() {
  return const <Landmark3D>[
    Landmark3D(0, 0, 0), // 0 wrist
    Landmark3D(-0.35, 0.35, 0), // 1 thumb_cmc
    Landmark3D(-0.55, 0.65, 0), // 2 thumb_mcp
    Landmark3D(-0.70, 0.85, 0), // 3 thumb_ip
    Landmark3D(-0.80, 1.05, 0), // 4 thumb_tip
    Landmark3D(-0.38, 0.95, 0), // 5 index_mcp
    Landmark3D(-0.45, 1.45, 0), // 6 index_pip
    Landmark3D(-0.49, 1.78, 0), // 7 index_dip
    Landmark3D(-0.52, 2.10, 0), // 8 index_tip
    Landmark3D(0, 1, 0), // 9 middle_mcp
    Landmark3D(0, 1.55, 0), // 10 middle_pip
    Landmark3D(0, 1.95, 0), // 11 middle_dip
    Landmark3D(0, 2.35, 0), // 12 middle_tip
    Landmark3D(0.38, 0.95, 0), // 13 ring_mcp
    Landmark3D(0.45, 1.42, 0), // 14 ring_pip
    Landmark3D(0.49, 1.72, 0), // 15 ring_dip
    Landmark3D(0.52, 2.00, 0), // 16 ring_tip
    Landmark3D(0.68, 0.80, 0), // 17 pinky_mcp
    Landmark3D(0.80, 1.15, 0), // 18 pinky_pip
    Landmark3D(0.88, 1.40, 0), // 19 pinky_dip
    Landmark3D(0.95, 1.65, 0), // 20 pinky_tip
  ];
}

List<Landmark3D> closedFist() {
  return const <Landmark3D>[
    Landmark3D(0, 0, 0), // 0 wrist
    Landmark3D(-0.30, 0.35, 0.05), // 1 thumb_cmc
    Landmark3D(-0.20, 0.65, 0.15), // 2 thumb_mcp
    Landmark3D(0.05, 0.85, 0.20), // 3 thumb_ip
    Landmark3D(0.30, 0.90, 0.20), // 4 thumb_tip
    Landmark3D(-0.38, 0.95, 0), // 5 index_mcp
    Landmark3D(-0.42, 1.05, 0.15), // 6 index_pip
    Landmark3D(-0.38, 0.90, 0.25), // 7 index_dip
    Landmark3D(-0.30, 0.80, 0.20), // 8 index_tip
    Landmark3D(0, 1, 0), // 9 middle_mcp
    Landmark3D(0, 1.10, 0.15), // 10 middle_pip
    Landmark3D(-0.02, 0.95, 0.25), // 11 middle_dip
    Landmark3D(0.05, 0.82, 0.20), // 12 middle_tip
    Landmark3D(0.38, 0.95, 0), // 13 ring_mcp
    Landmark3D(0.42, 1.02, 0.15), // 14 ring_pip
    Landmark3D(0.38, 0.88, 0.25), // 15 ring_dip
    Landmark3D(0.32, 0.78, 0.20), // 16 ring_tip
    Landmark3D(0.68, 0.80, 0), // 17 pinky_mcp
    Landmark3D(0.70, 0.90, 0.15), // 18 pinky_pip
    Landmark3D(0.66, 0.80, 0.25), // 19 pinky_dip
    Landmark3D(0.60, 0.72, 0.20), // 20 pinky_tip
  ];
}

List<Landmark3D> pointIndex() {
  final open = openPalm();
  final fist = closedFist();
  return <Landmark3D>[
    fist[0], // wrist
    fist[1], // thumb curled across the palm
    fist[2],
    fist[3],
    fist[4],
    open[5], // index extended, as in openPalm
    open[6],
    open[7],
    open[8],
    fist[9], // middle curled
    fist[10],
    fist[11],
    fist[12],
    fist[13], // ring curled
    fist[14],
    fist[15],
    fist[16],
    fist[17], // pinky curled
    fist[18],
    fist[19],
    fist[20],
  ];
}

List<Landmark3D> letterL() {
  final open = openPalm();
  final fist = closedFist();
  return <Landmark3D>[
    open[0], // wrist
    const Landmark3D(-0.35, 0.35, 0), // thumb_cmc
    const Landmark3D(-0.70, 0.45, 0), // thumb_mcp, extended sideways
    const Landmark3D(-1.00, 0.50, 0), // thumb_ip
    const Landmark3D(-1.30, 0.55, 0), // thumb_tip
    open[5], // index extended up
    open[6],
    open[7],
    open[8],
    fist[9], // middle curled
    fist[10],
    fist[11],
    fist[12],
    fist[13], // ring curled
    fist[14],
    fist[15],
    fist[16],
    fist[17], // pinky curled
    fist[18],
    fist[19],
    fist[20],
  ];
}

List<Landmark3D> translate(
  List<Landmark3D> pose,
  double dx,
  double dy,
  double dz,
) {
  return pose
      .map((point) => Landmark3D(point.x + dx, point.y + dy, point.z + dz))
      .toList(growable: false);
}

List<Landmark3D> scale(List<Landmark3D> pose, double factor) {
  return pose
      .map(
        (point) =>
            Landmark3D(point.x * factor, point.y * factor, point.z * factor),
      )
      .toList(growable: false);
}
