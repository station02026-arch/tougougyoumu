import 'dart:ui';

class ConnectionPoint {
  final Offset position;
  final String gender;
  final String typeStr; 
  final String? size;
  final double angle; // Orientation in degrees (0 = Right, 90 = Down, etc.)

  ConnectionPoint(
    this.position, 
    this.gender, {
    this.typeStr = 'unknown', 
    this.size, 
    this.angle = 0,
  });
}
