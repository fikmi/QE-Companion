import 'package:flutter/material.dart';
import 'package:percent_indicator/percent_indicator.dart';
import 'package:fl_chart/fl_chart.dart';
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

  // États du Quiz
  int _score = 0;
  int _currentQIndex = 0;
  List _quizQuestions = [];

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
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Erreur de synchronisation: $e")),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 5, // Bien 5 onglets maintenant
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: const Color.fromARGB(255, 230, 232, 250),
          foregroundColor: Colors.black87,
          elevation: 0,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.project['name'], style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              Text(
                "QE: ${widget.user['user']['name']} | ${widget.user['user']['role']}",
                style: TextStyle(fontSize: 10, color: Colors.indigo[400]),
              ),
            ],
          ),
          actions: [
            IconButton(onPressed: _refreshAll, icon: const Icon(Icons.refresh)),
            IconButton(onPressed: widget.onLogout, icon: const Icon(Icons.power_settings_new, color: Colors.redAccent)),
          ],
          bottom: const TabBar(
            isScrollable: true,
            labelColor: Colors.indigo,
            unselectedLabelColor: Colors.grey,
            indicatorColor: Colors.indigo,
            tabs: [
              Tab(text: "STRATÉGIE", icon: Icon(Icons.architecture)),
              Tab(text: "DORA KPI", icon: Icon(Icons.speed)),
              Tab(text: "TMMi", icon: Icon(Icons.verified_user)),
              Tab(text: "SUPPORT", icon: Icon(Icons.help_outline)),
              Tab(text: "QUIZ", icon: Icon(Icons.psychology)), // Nouvel onglet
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
                  _viewQuiz(), // Nouvelle vue
                ],
              ),
      ),
    );
  }

  // --- VUES DES ONGLETS ---

  Widget _viewStrategy() {
    double covVal = (double.tryParse(_data['coverage'].replaceAll('%', '')) ?? 0) / 100;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(children: [
        CircularPercentIndicator(
          radius: 60, lineWidth: 10, percent: covVal,
          center: Text(_data['coverage'], style: const TextStyle(fontWeight: FontWeight.bold)),
          progressColor: Colors.green,
          header: const Padding(padding: EdgeInsets.only(bottom: 15), child: Text("GLOBAL QUALITY COVERAGE")),
          circularStrokeCap: CircularStrokeCap.round,
        ),
        const Divider(height: 40),
        const Text("PYRAMIDE DES TESTS (RÉEL VS CIBLE)", style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 20),
        Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
          QePyramid(label: "SITUATION", data: _data['pyramid']['real'], color: Colors.blueGrey),
          QePyramid(label: "CIBLE QE", data: _data['pyramid']['target'], color: Colors.teal),
        ]),
        const SizedBox(height: 30),
        _infoCard("Analyse Strategy", "La base unitaire est le socle de votre stabilité. Visez un Shift-Left accru."),
      ]),
    );
  }

  Widget _viewDora() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
          _doraBox("DEPLOYS", _data['dora']['freq'], Colors.blue),
          _doraBox("CFR", _data['dora']['cfr'], Colors.orange),
          _doraBox("MTTR", _data['dora']['mttr'], Colors.red),
        ]),
        const SizedBox(height: 40),
        const Text("ÉVOLUTION DE L'ACTIVITÉ (7j)", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
        const SizedBox(height: 20),
        Expanded(child: _buildChart()),
      ]),
    );
  }

  Widget _viewTmmi() {
    return Column(children: [
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 15),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [2, 3, 4, 5].map((l) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 5),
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
              activeColor: Colors.teal,
              title: Text(q['practice'], style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
              subtitle: Text(q['goal'], style: const TextStyle(fontSize: 11, color: Colors.grey)),
              value: q['is_completed'],
              onChanged: (v) async {
                await _api.updateTmmiStatus(q['id'], widget.project['id'], v!);
                _refreshAll();
              },
            );
          },
        ),
      ),
      const Text("MATURITÉ PAR PALIER", style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey)),
      _buildTmmiScoresView(),
    ]);
  }

  Widget _viewSupport() {
    if (_supportContent.isEmpty) return const Center(child: Text("Aucune documentation disponible."));
    return ListView.builder(
      padding: const EdgeInsets.all(15),
      itemCount: _supportContent.length,
      itemBuilder: (context, index) {
        final item = _supportContent[index];
        return Card(
          elevation: 0,
          shape: RoundedRectangleBorder(side: BorderSide(color: Colors.grey[200]!), borderRadius: BorderRadius.circular(10)),
          margin: const EdgeInsets.only(bottom: 10),
          child: ExpansionTile(
            leading: Icon(_mapIcon(item['icon'])),
            title: Text(item['title'], style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text(item['category'] ?? "Général", style: const TextStyle(fontSize: 12)),
            children: [
              Padding(
                padding: const EdgeInsets.all(15),
                child: Text(item['content'], style: const TextStyle(height: 1.5, color: Colors.black87)),
              )
            ],
          ),
        );
      },
    );
  }

  Widget _viewQuiz() {
    if (_quizQuestions.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.psychology, size: 80, color: Colors.indigo),
            const SizedBox(height: 20),
            const Text("Prêt pour le QE Challenge ?", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            ElevatedButton(
              onPressed: _startQuiz, 
              child: const Text("DÉMARRER LE QUIZ (10 Q)")
            ),
          ],
        )
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          LinearProgressIndicator(value: (_currentQIndex + 1) / _quizQuestions.length),
          const SizedBox(height: 20),
          Text("Question ${_currentQIndex + 1}/${_quizQuestions.length}", style: const TextStyle(color: Colors.grey)),
          const SizedBox(height: 10),
          Text(_quizQuestions[_currentQIndex]['question'], 
               style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
          const SizedBox(height: 30),
          ...List.generate(4, (i) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 50),
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.indigo,
                  side: const BorderSide(color: Colors.indigoAccent)
                ),
                onPressed: () => _submitAnswer(i),
                child: Text(_quizQuestions[_currentQIndex]['options'][i]),
              ),
            );
          }),
        ],
      ),
    );
  }

  // --- LOGIQUE DU QUIZ ---

  void _startQuiz() async {
    setState(() => _isLoading = true);
    final qs = await _api.getQuizQuestions();
    setState(() {
      _quizQuestions = qs;
      _score = 0;
      _currentQIndex = 0;
      _isLoading = false;
    });
  }

  void _submitAnswer(int index) {
    if (index == _quizQuestions[_currentQIndex]['answer']) {
      _score++;
    }

    if (_currentQIndex < _quizQuestions.length - 1) {
      setState(() => _currentQIndex++);
    } else {
      _showResult();
    }
  }

  void _showResult() {
    String msg = _score >= 8 ? "🌟 Expert QE ! Félicitations !" : 
                 _score >= 5 ? "👍 Pas mal ! Continue tes efforts." : "📚 Retourne réviser le support !";
    
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (c) => AlertDialog(
        title: const Text("Quiz Terminé !"),
        content: Text("Ton score : $_score / ${_quizQuestions.length}\n\n$msg"),
        actions: [
          TextButton(onPressed: () { 
            Navigator.pop(c); 
            setState(() => _quizQuestions = []); 
          }, child: const Text("RETOUR"))
        ],
      ),
    );
  }

  // --- HELPERS GRAPHIQUES ---

  IconData _mapIcon(String? iconName) {
    switch (iconName) {
      case 'speed': return Icons.speed;
      case 'architecture': return Icons.architecture;
      case 'verified_user': return Icons.verified_user;
      case 'lightbulb': return Icons.lightbulb_outline;
      default: return Icons.help_outline;
    }
  }

  Widget _doraBox(String t, String v, Color c) => Column(children: [
    Text(t, style: TextStyle(color: c, fontWeight: FontWeight.bold, fontSize: 11)),
    const SizedBox(height: 5),
    Text(v, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
  ]);

  Widget _infoCard(String t, String s) => Card(
    elevation: 0,
    color: Colors.indigo[50],
    child: ListTile(
      leading: const Icon(Icons.auto_awesome, color: Colors.indigo),
      title: Text(t, style: const TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Text(s),
    ),
  );

  Widget _buildTmmiScoresView() {
    return Container(
      padding: const EdgeInsets.all(15), height: 90,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: _tmmiScores.length,
        itemBuilder: (c, i) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: LinearPercentIndicator(
            width: 85, lineHeight: 14, percent: _tmmiScores[i]['percentage'] / 100,
            center: Text("L${_tmmiScores[i]['level']}", style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold)),
            progressColor: Colors.teal, barRadius: const Radius.circular(10),
          ),
        ),
      ),
    );
  }

  Widget _buildChart() {
    List<double> pts = (_data["trends"] as List).map((e) => (e as num).toDouble()).toList();
    return LineChart(LineChartData(
      gridData: const FlGridData(show: false),
      titlesData: const FlTitlesData(show: false),
      borderData: FlBorderData(show: false),
      lineBarsData: [
        LineChartBarData(
          spots: pts.asMap().entries.map((e) => FlSpot(e.key.toDouble(), e.value)).toList(),
          isCurved: true, color: Colors.indigo, barWidth: 4, 
          dotData: const FlDotData(show: false),
          belowBarData: BarAreaData(show: true, color: Colors.indigo.withOpacity(0.1)),
        ),
      ],
    ));
  }
}