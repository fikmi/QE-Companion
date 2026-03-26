import 'package:flutter/material.dart';
import 'api_service.dart';

class LoginView extends StatefulWidget {
  final Function(Map) onLogin;
  const LoginView({super.key, required this.onLogin});

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  final TextEditingController _emailCtrl = TextEditingController();
  final TextEditingController _otpCtrl = TextEditingController();
  bool _otpSent = false;
  final ApiService _api = ApiService();

  void _handleAction() async {
    if (!_otpSent) {
      await _api.loginRequest(_emailCtrl.text);
      setState(() => _otpSent = true);
    } else {
      var user = await _api.verifyOtp(_emailCtrl.text, _otpCtrl.text);
      if (user != null) widget.onLogin(user);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 195, 197, 223),
      body: Center(
        child: Card(
          child: Container(
            width: 320, padding: const EdgeInsets.all(25),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Text("🛡️ QE LOGIN", style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              const SizedBox(height: 15),
              TextField(controller: _emailCtrl, decoration: const InputDecoration(labelText: "Email", border: OutlineInputBorder())),
              if (_otpSent) ...[
                const SizedBox(height: 10),
                TextField(controller: _otpCtrl, decoration: const InputDecoration(labelText: "Code OTP", border: OutlineInputBorder())),
              ],
              const SizedBox(height: 20),
              ElevatedButton(onPressed: _handleAction, child: Text(_otpSent ? "VÉRIFIER" : "RECEVOIR CODE")),
            ]),
          ),
        ),
      ),
    );
  }
}