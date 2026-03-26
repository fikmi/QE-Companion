import 'package:flutter/material.dart';
import 'login_view.dart';
import 'dashboard_view.dart';

void main() {
  runApp(const QeCompanionApp());
}

class QeCompanionApp extends StatelessWidget {
  const QeCompanionApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'QE Companion',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.indigo,
        brightness: Brightness.light,
      ),
      // On démarre directement sur l'orchestrateur
      home: const AppOrchestrator(),
    );
  }
}

class AppOrchestrator extends StatefulWidget {
  const AppOrchestrator({super.key});

  @override
  State<AppOrchestrator> createState() => _AppOrchestratorState();
}

class _AppOrchestratorState extends State<AppOrchestrator> {
  // Stockage de l'utilisateur connecté
  Map? _currentUser;

  // Projet par défaut (Puisque nous avons supprimé ProjectView)
  final Map _defaultProject = {
    "id": 1,
    "name": "QE Command Center - Global"
  };

  @override
  Widget build(BuildContext context) {
    // 1. Si l'utilisateur n'est pas connecté -> Page de Login
    if (_currentUser == null) {
      return const LoginView(); 
      // Note : Dans ta LoginView consolidée, le Navigator.pushReplacement 
      // gérera le passage au Dashboard. Mais pour une persistence simple :
    }

    // 2. Si connecté -> Dashboard direct
    return DashboardView(
      user: _currentUser!,
      project: _defaultProject,
      onLogout: () {
        setState(() => _currentUser = null);
      },
    );
  }
}