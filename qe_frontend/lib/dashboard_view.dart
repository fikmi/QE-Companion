import 'package:flutter/material.dart';
import 'package:percent_indicator/percent_indicator.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:file_picker/file_picker.dart'; // N'oublie pas d'ajouter au pubspec.yaml
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'api_service.dart';
import 'widgets/qe_pyramid.dart';

class DashboardView extends StatefulWidget {
  final Map user;
  final Map project;
  final VoidCallback onLogout;

  const DashboardView({
    super.key,
    required this.user,
    required this.project,
    required this.onLogout,
  });

  @override
  State<DashboardView> createState() => _DashboardViewState();
}

class _DashboardViewState extends State<DashboardView> {
  final ApiService _api = ApiService();

  // États globaux
  bool _isLoading = true;
  int _currentTmmiLevel = 2;
  List _tmmiQs = [];
  List _tmmiScores = [];
  List _supportContent = [];

  // États du Quiz (Consolidés avec correction)
  int _score = 0;
  int _currentQIndex = 0;
  List _quizQuestions = [];
  int? _selectedAnswerIndex;
  bool _showCorrection = false;

  Map _data = {
    "coverage": "0%",
    "pyramid": {
      "real": {"unit": 0, "int": 0, "ui": 0},
      "target": {"unit": 60, "int": 30, "ui": 10}
    },
    "dora": {"freq": "0", "cfr": "0%", "mttr": "0m"},
    "trends": [0, 0, 0, 0, 0, 0, 0]
  };

  @override
  void initState() {
    super.initState();
    _refreshAll();
  }

  Future<void> _refreshAll() async {
    setState(() => _isLoading = true);
    try {
      final dashboardData = await _api.getDashboard(widget.project['id']);
      final tmmiQuestions = await _api.getTmmiQuestions(_currentTmmiLevel, widget.project['id']);
      final scores = await _api.getTmmiScores(widget.project['id']);
      final support = await _api.getSupportContent();

      setState(() {
        _data = dashboardData;
        _tmmiQs = tmmiQuestions;
        _tmmiScores = scores;
        _supportContent = support;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      _showSnackBar("Erreur de synchronisation: $e");
    }
  }

  // --- NOUVEAU : IMPORT CSV ---
  Future<void> _importCsv() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['csv'],
    );

    if (result != null) {
      setState(() => _isLoading = true);
      var request = http.MultipartRequest(
        'POST', 
        Uri.parse('${_api.baseUrl}/dashboard/import-csv/${widget.project['id']}')
      );
      
      // Adaptation pour le web et le mobile
      if (result.files.first.bytes != null) {
        request.files.add(http.MultipartFile.fromBytes('file', result.files.first.bytes!, filename: 'data.csv'));
      }
      
      var response = await request.send();
      if (response.statusCode == 200) {
        _showSnackBar("✅ Données CSV importées !");
        _refreshAll();
      } else {
        _showSnackBar("❌ Échec de l'import");
        setState(() => _isLoading = false);
      }
    }
  }

  void _showSnackBar(String msg) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 5,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: const Color.fromARGB(255, 240, 242, 255),
          elevation: 0,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.project['name'], style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.indigo)),
              Text("User: ${widget.user['full_name']} (${widget.user['user_id']})", 
                   style: const TextStyle(fontSize: 10, color: Colors.grey)),
            ],
          ),
          actions: [
            IconButton(onPressed: _importCsv, icon: const Icon(Icons.upload_file, color: Colors.blue), tooltip: "Importer CSV"),
            IconButton(onPressed: _refreshAll, icon: const Icon(Icons.refresh)),
            IconButton(onPressed: widget.onLogout, icon: const Icon(Icons.logout, color: Colors.redAccent)),
          ],
          bottom: const TabBar(
            isScrollable: true,
            indicatorColor: Colors.indigo,
            labelColor: Colors.indigo,
            tabs: [
              Tab(text: "STRATÉGIE", icon: Icon(Icons.architecture)),
              Tab(text: "DORA KPI", icon: Icon(Icons.speed)),
              Tab(text: "TMMi", icon: Icon(Icons.verified_user)),
              Tab(text: "SUPPORT", icon: Icon(Icons.help_outline)),
              Tab(text: "QUIZ", icon: Icon(Icons.psychology)),
            ],
          ),
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : TabBarView(
                children: [
                  _viewStrategy(),
                  _viewDora(),
                  _viewTmmi(),
                  _viewSupport(),
                  _viewQuiz(),
                ],
              ),
      ),
    );
  }

  // --- VUE QUIZ (AVEC CORRECTION) ---
  Widget _viewQuiz() {
    if (_quizQuestions.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.psychology, size: 80, color: Colors.indigo),
            const SizedBox(height: 20),
            const Text("Challenge QE", style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            const Text("Testez vos connaissances en Qualité Logicielle"),
            const SizedBox(height: 30),
            ElevatedButton(onPressed: _startQuiz, child: const Text("DÉMARRER LE QUIZ")),
          ],
        ),
      );
    }

    final q = _quizQuestions[_currentQIndex];
    final int correctAnswer = q['answer'];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(25),
      child: Column(
        children: [
          LinearProgressIndicator(value: (_currentQIndex + 1) / _quizQuestions.length, color: Colors.indigo),
          const SizedBox(height: 20),
          Text("Question ${_currentQIndex + 1} / ${_quizQuestions.length}", style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 20),
          Text(q['question'], style: const TextStyle(fontSize: 18), textAlign: TextAlign.center),
          const SizedBox(height: 30),
          ...List.generate(q['options'].length, (i) {
            Color btnColor = Colors.white;
            if (_showCorrection) {
              if (i == correctAnswer) btnColor = Colors.green[100]!;
              if (i == _selectedAnswerIndex && i != correctAnswer) btnColor = Colors.red[100]!;
            }

            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 60),
                  backgroundColor: btnColor,
                  side: BorderSide(color: _showCorrection && i == correctAnswer ? Colors.green : Colors.indigo),
                ),
                onPressed: _showCorrection ? null : () => _submitAnswer(i),
                child: Text(q['options'][i], style: const TextStyle(color: Colors.black87)),
              ),
            );
          }),
        ],
      ),
    );
  }

  void _startQuiz() async {
    setState(() => _isLoading = true);
    final qs = await _api.getQuizQuestions();
    setState(() {
      _quizQuestions = qs;
      _score = 0;
      _currentQIndex = 0;
      _showCorrection = false;
      _selectedAnswerIndex = null;
      _isLoading = false;
    });
  }

  void _submitAnswer(int index) {
    setState(() {
      _selectedAnswerIndex = index;
      _showCorrection = true;
      if (index == _quizQuestions[_currentQIndex]['answer']) _score++;
    });

    Future.delayed(const Duration(milliseconds: 1500), () {
      if (!mounted) return;
      if (_currentQIndex < _quizQuestions.length - 1) {
        setState(() {
          _currentQIndex++;
          _showCorrection = false;
          _selectedAnswerIndex = null;
        });
      } else {
        _showResult();
      }
    });
  }

  void _showResult() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (c) => AlertDialog(
        title: const Text("Résultat Final"),
        content: Text("Votre Score: $_score / ${_quizQuestions.length}"),
        actions: [
          TextButton(onPressed: () {
            Navigator.pop(c);
            setState(() => _quizQuestions = []);
          }, child: const Text("TERMINER"))
        ],
      ),
    );
  }

  // --- AUTRES VUES (STRATÉGIE, DORA, TMMi, SUPPORT) ---
  // (Garder tes widgets _viewStrategy, _viewDora, etc. tels quels ou simplifiés)

  Widget _viewStrategy() {
    double covVal = (double.tryParse(_data['coverage'].replaceAll('%', '')) ?? 0) / 100;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(children: [
        CircularPercentIndicator(
          radius: 60, lineWidth: 10, percent: covVal,
          center: Text(_data['coverage'], style: const TextStyle(fontWeight: FontWeight.bold)),
          progressColor: Colors.green,
          header: const Padding(padding: EdgeInsets.only(bottom: 15), child: Text("QUALITÉ GLOBALE")),
          circularStrokeCap: CircularStrokeCap.round,
        ),
        const SizedBox(height: 30),
        Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
          QePyramid(label: "RÉEL", data: _data['pyramid']['real'], color: Colors.blueGrey),
          QePyramid(label: "CIBLE", data: _data['pyramid']['target'], color: Colors.teal),
        ]),
        const SizedBox(height: 20),
        _infoCard("Conseil QE", "Renforcez vos tests unitaires pour stabiliser la pyramide."),
      ]),
    );
  }

  Widget _viewDora() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
          _doraBox("FREQ", _data['dora']['freq'], Colors.blue),
          _doraBox("CFR", _data['dora']['cfr'], Colors.orange),
          _doraBox("MTTR", _data['dora']['mttr'], Colors.red),
        ]),
        const SizedBox(height: 40),
        const Text("TENDANCE ACTIVITÉ (7j)", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
        const SizedBox(height: 20),
        Expanded(child: _buildChart()),
      ]),
    );
  }

  Widget _viewTmmi() {
    return Column(children: [
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(children: [2, 3, 4, 5].map((l) => Padding(
          padding: const EdgeInsets.all(8.0),
          child: ChoiceChip(
            label: Text("Niveau $l"),
            selected: _currentTmmiLevel == l,
            onSelected: (v) { setState(() => _currentTmmiLevel = l); _refreshAll(); },
          ),
        )).toList()),
      ),
      Expanded(
        child: ListView.builder(
          itemCount: _tmmiQs.length,
          itemBuilder: (context, i) {
            final q = _tmmiQs[i];
            return CheckboxListTile(
              title: Text(q['practice'], style: const TextStyle(fontSize: 14)),
              value: q['is_completed'],
              onChanged: (v) async {
                await _api.updateTmmiStatus(q['id'], widget.project['id'], v!);
                _refreshAll();
              },
            );
          },
        ),
      ),
    ]);
  }

  Widget _viewSupport() {
    return ListView.builder(
      padding: const EdgeInsets.all(10),
      itemCount: _supportContent.length,
      itemBuilder: (context, i) {
        final item = _supportContent[i];
        return Card(
          child: ExpansionTile(
            leading: Icon(_mapIcon(item['icon'])),
            title: Text(item['title']),
            children: [Padding(padding: const EdgeInsets.all(15), child: Text(item['content']))],
          ),
        );
      },
    );
  }

  // --- HELPERS ---
  IconData _mapIcon(String? iconName) {
    if (iconName == 'speed') return Icons.speed;
    if (iconName == 'architecture') return Icons.architecture;
    return Icons.help_outline;
  }

  Widget _doraBox(String t, String v, Color c) => Column(children: [
    Text(t, style: TextStyle(color: c, fontWeight: FontWeight.bold, fontSize: 10)),
    Text(v, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
  ]);

  Widget _infoCard(String t, String s) => Card(
    color: Colors.indigo[50],
    child: ListTile(leading: const Icon(Icons.tips_and_updates), title: Text(t), subtitle: Text(s)),
  );

  Widget _buildChart() {
    List<double> pts = (_data["trends"] as List).map((e) => (e as num).toDouble()).toList();
    return LineChart(LineChartData(
      gridData: const FlGridData(show: false),
      titlesData: const FlTitlesData(show: false),
      lineBarsData: [
        LineChartBarData(
          spots: pts.asMap().entries.map((e) => FlSpot(e.key.toDouble(), e.value)).toList(),
          isCurved: true, color: Colors.indigo, barWidth: 3, dotData: const FlDotData(show: false),
        ),
      ],
    ));
  }
}