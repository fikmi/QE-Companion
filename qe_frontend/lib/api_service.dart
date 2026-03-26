import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter/foundation.dart'; 

class ApiService {
  // Utilise 'localhost' ou '127.0.0.1' pour Chrome
  final String baseUrl = "http://127.0.0.1:8000/api";

  // --- AUTHENTIFICATION ---
  Future<Map?> loginRequest(String email, String userId) async {
    final res = await http.post(
      Uri.parse('$baseUrl/auth/request-otp'), 
      headers: {"Content-Type": "application/json"}, 
      body: jsonEncode({
        "identifier": email, // gardé pour la compatibilité backend
        "user_id": userId    // nouvel identifiant transmis
      })
    );
    return res.statusCode == 200 ? jsonDecode(res.body) : null;
  }

  Future<Map?> verifyOtp(String email, String code) async {
    final res = await http.post(Uri.parse('$baseUrl/auth/verify-otp'), 
        headers: {"Content-Type": "application/json"}, 
        body: jsonEncode({"identifier": email, "code": code}));
    return res.statusCode == 200 ? jsonDecode(res.body) : null;
  }

  // --- DASHBOARD ---
  Future<Map> getDashboard(int pid) async {
    final res = await http.get(Uri.parse('$baseUrl/dashboard/$pid'));
    return jsonDecode(res.body);
  }

  // --- TMMi ---
  Future<List> getTmmiQuestions(int level, int projectId) async {
    final res = await http.get(Uri.parse('$baseUrl/tmmi/questions/$level/$projectId'));
    return jsonDecode(res.body);
  }

  Future<void> updateTmmiStatus(int qid, int pid, bool status) async {
    await http.post(Uri.parse('$baseUrl/tmmi/assess'), 
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"question_id": qid, "project_id": pid, "completed": status}));
  }

  Future<List> getTmmiScores(int projectId) async {
    try {
      final res = await http.get(Uri.parse('$baseUrl/tmmi/score/$projectId'));
      if (res.statusCode == 200) {
        return jsonDecode(res.body) as List;
      }
    } catch (e) {
      debugPrint("Erreur scores TMMi: $e");
    }
    return [];
  }

  // --- SUPPORT ---
  Future<List> getSupportContent() async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/support/content'));
      if (response.statusCode == 200) {
        return jsonDecode(response.body) as List;
      }
    } catch (e) {
      debugPrint("Erreur HTTP Support : $e");
    }
    return [];
  }

  // --- QUIZ (Ajouté et corrigé) ---
  Future<List> getQuizQuestions() async {
    try {
      final res = await http.get(Uri.parse('$baseUrl/quiz/questions'));
      if (res.statusCode == 200) {
        return jsonDecode(res.body) as List;
      }
    } catch (e) {
      debugPrint("Erreur HTTP Quiz : $e");
    }
    return [];
  }
}