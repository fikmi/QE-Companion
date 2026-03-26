import 'package:flutter/material.dart';
import 'login_view.dart';
import 'project_view.dart';
import 'dashboard_view.dart';

void main() => runApp(const MaterialApp(home: AppOrchestrator(), debugShowCheckedModeBanner: false));

class AppOrchestrator extends StatefulWidget {
  const AppOrchestrator({super.key});
  @override State<AppOrchestrator> createState() => _AppOrchestratorState();
}

class _AppOrchestratorState extends State<AppOrchestrator> {
  Map? _user; Map? _project;

  @override
  Widget build(BuildContext context) {
    if (_user == null) return LoginView(onLogin: (u) => setState(() => _user = u));
    if (_project == null) return ProjectView(onSelect: (p) => setState(() => _project = p));
    return DashboardView(user: _user!, project: _project!, onLogout: () => setState(() { _user = null; _project = null; }));
  }
}