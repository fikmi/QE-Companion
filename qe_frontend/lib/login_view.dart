import 'package:flutter/material.dart';
import 'api_service.dart';
import 'dashboard_view.dart';

class LoginView extends StatefulWidget {
  const LoginView({super.key});

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  final ApiService _api = ApiService();
  
  // Contrôleurs
  final TextEditingController _idController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _otpController = TextEditingController();

  bool _isOtpStep = false;
  bool _isLoading = false;

  // --- LOGIQUE : DEMANDE OTP ---
  void _handleRequestOtp() async {
    if (_idController.text.isEmpty || _emailController.text.isEmpty) {
      _showError("Veuillez remplir l'identifiant et l'email.");
      return;
    }

    setState(() => _isLoading = true);
    final res = await _api.loginRequest(_emailController.text, _idController.text);
    setState(() => _isLoading = false);

    if (res != null) {
      setState(() => _isOtpStep = true);
    } else {
      _showError("Erreur lors de l'envoi du code. Vérifiez vos accès.");
    }
  }

  // --- LOGIQUE : VERIFICATION OTP & REDIRECTION DIRECTE ---
  void _handleVerifyOtp() async {
    setState(() => _isLoading = true);
    final userData = await _api.verifyOtp(_emailController.text, _otpController.text);
    setState(() => _isLoading = false);

    if (userData != null) {
      // Redirection DIRECTE vers le Dashboard avec un projet par défaut (ID: 1)
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => DashboardView(
            user: userData,
            project: {"id": 1, "name": "QE Command Center - Global"},
            onLogout: () => Navigator.pushReplacement(
              context, MaterialPageRoute(builder: (context) => const LoginView())
            ),
          ),
        ),
      );
    } else {
      _showError("Code OTP invalide.");
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 400),
          padding: const EdgeInsets.all(30),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.security, size: 80, color: Colors.indigo),
              const SizedBox(height: 20),
              const Text(
                "QE COMPANION",
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, letterSpacing: 1.5),
              ),
              const Text("Quality Excellence Hub", style: TextStyle(color: Colors.grey)),
              const SizedBox(height: 40),
              
              if (!_isOtpStep) ...[
                // ÉTAPE 1 : IDENTIFIANTS
                TextField(
                  controller: _idController,
                  decoration: InputDecoration(
                    labelText: "Identifiant QE (ex: QE-001)",
                    prefixIcon: const Icon(Icons.badge_outlined),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
                const SizedBox(height: 15),
                TextField(
                  controller: _emailController,
                  decoration: InputDecoration(
                    labelText: "Email Professionnel",
                    prefixIcon: const Icon(Icons.email_outlined),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
                const SizedBox(height: 25),
                _isLoading 
                  ? const CircularProgressIndicator()
                  : ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 55),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        backgroundColor: Colors.indigo,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: _handleRequestOtp,
                      child: const Text("RECEVOIR LE CODE OTP"),
                    ),
              ] else ...[
                // ÉTAPE 2 : CODE OTP
                const Text("Entrez le code reçu par email"),
                const SizedBox(height: 20),
                TextField(
                  controller: _otpController,
                  textAlign: TextAlign.center,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, letterSpacing: 10),
                  decoration: InputDecoration(
                    hintText: "000000",
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
                const SizedBox(height: 25),
                _isLoading 
                  ? const CircularProgressIndicator()
                  : ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 55),
                        backgroundColor: Colors.teal,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: _handleVerifyOtp,
                      child: const Text("VÉRIFIER & CONNECTER"),
                    ),
                TextButton(
                  onPressed: () => setState(() => _isOtpStep = false),
                  child: const Text("Retour"),
                )
              ],
            ],
          ),
        ),
      ),
    );
  }
}