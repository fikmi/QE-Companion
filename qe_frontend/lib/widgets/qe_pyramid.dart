import 'package:flutter/material.dart';

class QePyramid extends StatelessWidget {
  final Map data; // {"unit": 60, "int": 30, "ui": 10}
  final String label;
  final Color color;

  const QePyramid({super.key, required this.data, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
        const SizedBox(height: 10),
        _buildLayer("UI", data['ui'] ?? 0, color.withOpacity(0.4), 80),
        _buildLayer("INT", data['int'] ?? 0, color.withOpacity(0.7), 110),
        _buildLayer("UNIT", data['unit'] ?? 0, color, 140),
      ],
    );
  }

  Widget _buildLayer(String name, int val, Color c, double w) => Container(
    width: w, height: 30, margin: const EdgeInsets.symmetric(vertical: 2),
    decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(5)),
    child: Center(child: Text("$name: $val%", style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold))),
  );
}