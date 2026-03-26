import 'package:flutter/material.dart';

class ProjectView extends StatelessWidget {
  final Function(Map) onSelect;
  const ProjectView({super.key, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("MES PROJETS")),
      body: Center(
        child: InkWell(
          onTap: () => onSelect({"id": 1, "name": "Release Titan V2"}),
          child: Card(
            color: Colors.indigo[50],
            child: Container(
              padding: const EdgeInsets.all(40),
              child: const Text("🚀 ACCÉDER À :\nRELEASE TITAN V2", textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
        ),
      ),
    );
  }
}