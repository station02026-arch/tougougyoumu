import 'package:flutter/material.dart';
import 'dart:math' as math;

class ShapeIcon extends StatelessWidget {
  final String type;
  final double size;
  final Color color;

  const ShapeIcon({
    super.key, 
    required this.type, 
    this.size = 24.0,
    this.color = Colors.black,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: ShapeIconPainter(type: type, color: color),
      ),
    );
  }
}

class ShapeIconPainter extends CustomPainter {
  final String type;
  final Color color;

  ShapeIconPainter({required this.type, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5 // Increased from 1.0 to match the "heft" of Drawing (3.0 vs 10 width)
      ..strokeCap = StrokeCap.round;

    final center = Offset(size.width / 2, size.height / 2);
    canvas.translate(center.dx, center.dy);
    
    // Scale: The drawing coordinates are roughly +/- 25px max. 
    // Button size is ~50-70px, Icon size is ~32px.
    // Drawing scale: Pipe width 10px. 
    // Icon scale: 32px box.
    // 25px radius -> 50px diam. 50 * 0.6 = 30.
    final scale = size.width / 50.0; 
    canvas.scale(scale);

    switch (type) {
      case 'pipe':
        const halfLenPx = 18.0; 
        const halfWidth = 5.0; // Width 10
        canvas.drawLine(const Offset(-halfLenPx, -halfWidth), const Offset(halfLenPx, -halfWidth), paint);
        canvas.drawLine(const Offset(-halfLenPx, halfWidth), const Offset(halfLenPx, halfWidth), paint);
        break;
      
      case 'socket':
      case 'reducing_socket':
        final rect = Rect.fromCenter(center: Offset.zero, width: 40, height: 16); // Width 40, Height 16
        canvas.drawRect(rect, paint);
        // Stop Lines
        canvas.drawLine(const Offset(-15, -8), const Offset(-15, 8), paint);
        canvas.drawLine(const Offset(15, -8), const Offset(15, 8), paint);
        break;
      
      case 'elbow':
        // Standard Elbow (Left to Up)
        // Matches DrawingPainter logic (Left Input, Top Output) w/ Stop Lines.
        
        final pathE = Path();
        // Outline Trace
        // Start Bottom-Left (Inner Corner Start) -> (-8, 8) ?? 
        // Logic: Inner Corner is (-8, -8). 
        // Left End: (-25, -8) to (-25, 8). 
        // Top End: (-8, -25) to (8, -25).
        
        // Let's trace the "Outer" boundary and "Inner" boundary.
        // Outer L: (-25, 8) -> (8, 8) -> (8, -25).
        pathE.moveTo(-18, 8); // Shortened Left Tip (from 25 to 18)
        pathE.lineTo(8, 8);   // Corner Outer
        pathE.lineTo(8, -18); // Shortened Top Tip
        
        // Inner L: (-25, -8) -> (-8, -8) -> (-8, -25).
        pathE.moveTo(-18, -8);
        pathE.lineTo(-8, -8); // Corner Inner
        pathE.lineTo(-8, -18);
        
        // Ends
        canvas.drawLine(const Offset(-18, -8), const Offset(-18, 8), paint); // Left End
        canvas.drawLine(const Offset(8, -18), const Offset(-8, -18), paint); // Top End
        
        // Body Strokes
        canvas.drawPath(pathE, paint);
        
        // Stop Lines (Inset from Tip)
        // Tip at 18. Stop lines at ~13? 
        // Left Stop Line
        canvas.drawLine(const Offset(-13, -8), const Offset(-13, 8), paint);
        // Top Stop Line
        canvas.drawLine(const Offset(-8, -13), const Offset(8, -13), paint);
        break;
        
      case 'tee':
        // T Shape (Horizontal Main, Branch Down)
        // Width 40 (matches Socket). Height 16? 
        // DrawingPainter: 
        // Main: 40x16. 
        // Branch: 20x16 (rotated). 
        // Unified Path.
        
        final tPath = Path();
        // Outline Trace
        // Top Edge
        tPath.moveTo(-20, -8); 
        tPath.lineTo(20, -8);
        
        // Right Edge
        tPath.lineTo(20, 8);
        
        // Bottom Right Under
        tPath.lineTo(8, 8); // Inset to Branch
        
        // Branch Right
        tPath.lineTo(8, 20); // Down to branch tip
        
        // Branch Bottom
        tPath.lineTo(-8, 20);
        
        // Branch Left
        tPath.lineTo(-8, 8); // Up to Main
        
        // Bottom Left Under
        tPath.lineTo(-20, 8);
        
        // Left Edge
        tPath.lineTo(-20, -8);
        
        tPath.close();
        canvas.drawPath(tPath, paint);
        
        // Stop Lines
        // Main Left
        canvas.drawLine(const Offset(-15, -8), const Offset(-15, 8), paint);
        // Main Right
        canvas.drawLine(const Offset(15, -8), const Offset(15, 8), paint);
        // Branch Down
        canvas.drawLine(const Offset(-8, 15), const Offset(8, 15), paint);
        break;
        
      case 'cap':
        canvas.drawCircle(Offset.zero, 8, paint);
        break;

      case 'valve':
        // Reverse Stop / Gate Valve (Specific Shape in DrawingPainter)
        // Left: Thread (-25..-15)
        // Center: Circle R13 with X
        // Right: Thin(13..19) + Box(19..31)
        
        // 1. Left Thread
        canvas.drawRect(const Rect.fromLTWH(-25, -7, 10, 14), paint);
        // Thread lines
        final threadP = Paint()..color = color..strokeWidth = 0.5..style = PaintingStyle.stroke;
        for(double x = -25; x < -15; x += 3) {
             canvas.drawLine(Offset(x, -6), Offset(x, 6), threadP);
        }

        // 2. Center Circle
        canvas.drawCircle(Offset.zero, 13, paint);
        // X inside
        canvas.drawLine(const Offset(-9, -9), const Offset(9, 9), paint);
        canvas.drawLine(const Offset(-9, 9), const Offset(9, -9), paint);

        // 3. Right Side
        canvas.drawRect(const Rect.fromLTWH(13, -4, 6, 8), paint); // Thin
        canvas.drawRect(const Rect.fromLTWH(19, -7, 12, 14), paint); // Box
        break;

      case 'stop_valve':
        // Stop Valve (Symmetrical Male Threads)
        // Left: Thread (-25..-15)
        canvas.drawRect(const Rect.fromLTWH(-25, -7, 10, 14), paint);
        final threadP = Paint()..color = color..strokeWidth = 0.5..style = PaintingStyle.stroke;
        for(double x = -25; x < -15; x += 3) {
             canvas.drawLine(Offset(x, -6), Offset(x, 6), threadP);
        }

        // Center: Circle R13 with X
        canvas.drawCircle(Offset.zero, 13, paint);
        canvas.drawLine(const Offset(-9, -9), const Offset(9, 9), paint);
        canvas.drawLine(const Offset(-9, 9), const Offset(9, -9), paint);

        // Right: Thread (15..25)
        canvas.drawRect(const Rect.fromLTWH(15, -7, 10, 14), paint);
        for(double x = 15; x < 25; x += 3) {
             canvas.drawLine(Offset(x, -6), Offset(x, 6), threadP);
        }
        break;

      case 'meter':
        // Meter Box with M
        final boxRect = Rect.fromCenter(center: Offset.zero, width: 30, height: 30);
        canvas.drawRect(boxRect, paint);
        
        final tp = TextPainter(
          text: TextSpan(text: 'M', style: TextStyle(color: color, fontSize: 20, fontWeight: FontWeight.bold)),
          textDirection: TextDirection.ltr
        );
        tp.layout();
        tp.paint(canvas, Offset(-tp.width/2, -tp.height/2));
        break;

      case 'eras_meter':
        // Eras Meter Fitting
        // Copy of DrawingPainter logic: 
        // Pipe(-20..-6), Nut(-6..4), Thin(4..10), Thread(10..22)
        // Adjust for Icon Scale (approx +/- 20 range)
        
        // 1. Pipe (Left)
        // Rect.fromLTWH(-20, -6, 14, 12)
        canvas.drawRect(const Rect.fromLTWH(-20, -6, 14, 12), paint);
        
        // 2. Nut (Middle)
        // Rect.fromLTWH(-6, -9, 10, 18)
        canvas.drawRect(const Rect.fromLTWH(-6, -9, 10, 18), paint);
        
        // 3. Thin Section
        // Rect.fromLTWH(4, -4, 6, 8)
        canvas.drawRect(const Rect.fromLTWH(4, -4, 6, 8), paint);
        
        // 4. Thread Section (Right)
        // Rect.fromLTWH(10, -7, 12, 14)
        canvas.drawRect(const Rect.fromLTWH(10, -7, 12, 14), paint);
        break;
           
      case 'eras_male':
        // Pipe - Nut - Taper
        canvas.drawRect(const Rect.fromLTWH(-20, -6, 14, 12), paint);
        canvas.drawRect(const Rect.fromLTWH(-6, -9, 10, 18), paint);
        final pt = Path();
        pt.moveTo(4, -6); pt.lineTo(16, -5); pt.lineTo(16, 5); pt.lineTo(4, 6); pt.close();
        canvas.drawPath(pt, paint);
        // Threads
        final threadP = Paint()..color = color..strokeWidth = 0.5..style = PaintingStyle.stroke;
        for(double x = 6; x < 16; x += 3) {
            canvas.drawLine(Offset(x, -5), Offset(x+2, 5), threadP);
        }
        break;

       case 'eras_female':
        // Pipe - Nut - Female
        canvas.drawRect(const Rect.fromLTWH(-20, -6, 14, 12), paint);
        canvas.drawRect(const Rect.fromLTWH(-6, -9, 10, 18), paint);
        canvas.drawRect(const Rect.fromLTWH(4, -7, 12, 14), paint);
        break;

       case 'shimoku':
        // Eras Female MINUS middle Nut, Joined.
        // Pipe (Left)
        // Original: -20 to -6 (W=14)
        canvas.drawRect(const Rect.fromLTWH(-20, -6, 14, 12), paint);
        
        // Female (Right)
        // Original: 4 to 16 (W=12)
        // Shift left by 10 (Nut width) -> Start at -6
        canvas.drawRect(const Rect.fromLTWH(-6, -7, 12, 14), paint);
        break;

       case 'eras_all':
        // 3 Stacked Cards (Opaque/Occluded look)
        // using Path difference to trim hidden parts
        
        final double w = 22;
        final double h = 26;
        final double r = 4;
        
        // Define Paths
        // Front (Bottom-Left)
        final p1 = Path()..addRRect(RRect.fromRectAndRadius(
            Rect.fromCenter(center: const Offset(-4, 4), width: w, height: h), 
            Radius.circular(r)
        ));
        
        // Middle
        final p2 = Path()..addRRect(RRect.fromRectAndRadius(
            Rect.fromCenter(center: const Offset(0, 0), width: w, height: h), 
            Radius.circular(r)
        ));
        
        // Back (Top-Right)
        final p3 = Path()..addRRect(RRect.fromRectAndRadius(
            Rect.fromCenter(center: const Offset(4, -4), width: w, height: h), 
            Radius.circular(r)
        ));
        
        // Calculate Visible Parts (Back to Front painting, but shapes are cut)
        // P3 is behind P2. Visible P3 = P3 - P2.
        final p3Visible = Path.combine(PathOperation.difference, p3, p2);
        
        // P2 is behind P1. Visible P2 = P2 - P1.
        final p2Visible = Path.combine(PathOperation.difference, p2, p1);
        
        // Draw
        canvas.drawPath(p3Visible, paint);
        canvas.drawPath(p2Visible, paint);
        canvas.drawPath(p1, paint); // Front card draws fully
        
        // Menu Lines on Front Card (Offset -4, 4)
        final lineP = Paint()..color = color..strokeWidth = 1.5..strokeCap = StrokeCap.round;
        final cx = -4.0;
        final cy = 4.0;
        // 3 lines
        canvas.drawLine(Offset(cx - 5, cy - 5), Offset(cx + 5, cy - 5), lineP);
        canvas.drawLine(Offset(cx - 5, cy), Offset(cx + 5, cy), lineP);
        canvas.drawLine(Offset(cx - 5, cy + 5), Offset(cx + 5, cy + 5), lineP);
        break;

       default:
        canvas.drawCircle(Offset.zero, 5, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
