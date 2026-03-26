# qe_frontend

A new Flutter project.

## Getting Started

Partenaire de code
Partenaire de code a dit
En tant que Lead QE, une application sans documentation est un outil mort-né. Pour que ton équipe (Dev, QA, Ops) et ta direction adoptent l'outil, voici le Guide Utilisateur Officiel de la QE Companion.

Tu peux copier ce contenu dans un fichier README.md à la racine de ton projet ou l'intégrer dans ton Wiki d'entreprise.

🛡️ Manuel Utilisateur : QE Command Center
Version : 1.0

Objectif : Pilotage en temps réel de la stratégie de test et de la performance DevOps (DORA).

🚀 1. Démarrage Rapide
Pré-requis
Navigateur : Chrome ou Edge (pour le support des exports CSV).

Backend : Le serveur Python (FastAPI) doit être actif sur http://127.0.0.1:8000.

Accès
Lancez l'application via Flutter Web. Au premier chargement, si les graphiques sont vides, utilisez le bouton "Éclair" (Bolt) en bas à droite pour injecter des données de simulation.

📊 2. Comprendre les Tableaux de Bord
Onglet A : Stratégie & Risque
Cet onglet est destiné à l'équipe technique pour valider la robustesse du build.

Code Coverage : Pourcentage de succès des tests exécutés.

Pyramide des Tests (Réel vs Target) : * Target : Le modèle idéal (60% Unit, 30% Integration, 10% UI).

Réel : La répartition actuelle de vos tests en base.

Recommandations QE : Système expert qui analyse l'écart entre le Réel et la Target. Si vous avez trop de tests UI, l'outil vous alertera sur les risques de flakiness (instabilité).

Onglet B : Performance DORA
Cet onglet est destiné au management et aux Leads pour mesurer l'agilité.

FREQ (Frequency) : Nombre de déploiements effectués.

CFR (Change Failure Rate) : Pourcentage de déploiements ayant entraîné un incident.

MTTR (Mean Time To Recovery) : Temps moyen nécessaire pour rétablir le service après une panne.

Graphique de Tendance : Visualisation du volume d'activité sur les 7 derniers jours.

🛠️ 3. Fonctionnalités de Support (Barre d'outils)
Icône	Action	Description
FR / EN	Toggle Langue	Bascule toute l'interface entre le Français et l'Anglais.
❓	Aide	Ouvre le guide méthodologique intégré.
📤	Import JSON	Permet d'injecter un fichier de résultats de tests externe (format .json).
📥	Export CSV	Télécharge l'historique complet des tests pour analyse dans Excel ou BI.
📁 4. Format d'Importation de Données
Si vous souhaitez importer des données manuellement via le bouton d'import, le fichier doit respecter le format suivant :

JSON
[
  { "type": "UNIT", "status": "PASS" },
  { "type": "INTEGRATION", "status": "FAIL" },
  { "type": "UI/E2E", "status": "PASS" }
]
💡 5. Lexique QE
Unit Test : Test rapide validant une fonction isolée.

Integration Test : Test vérifiant la communication entre deux modules/APIs.

UI/E2E Test : Test simulant le parcours utilisateur complet dans le navigateur.

Flakiness : Un test qui échoue de manière aléatoire sans changement de code (souvent les tests UI).

🆘 Dépannage
Les données ne s'affichent pas : Vérifiez que PostgreSQL est lancé et que l'URL du backend dans main.dart correspond à votre IP locale.

L'export ne télécharge rien : Vérifiez que vous n'avez pas de bloqueur de fenêtres surgissantes (Pop-up blocker) actif sur votre navigateur.


🛠️ Guide d'Installation Technique : QE Command CenterCe guide couvre l'installation du Backend (Python/FastAPI), de la Base de données (PostgreSQL) et du Frontend (Flutter Web).📋 1. Pré-requis SystèmeComposantVersion MinimalePython3.10+Flutter SDK3.16+ (Channel stable)PostgreSQL14+NavigateurChrome (recommandé pour Flutter Web)🗄️ 2. Configuration de la Base de Données (PostgreSQL)Connectez-vous à votre instance PostgreSQL.Créez la base de données :SQLCREATE DATABASE qe_db;
Créez l'utilisateur dédié (ou utilisez vos identifiants existants dans main.py) :SQLCREATE USER postgres WITH PASSWORD 'QEPass123';
GRANT ALL PRIVILEGES ON DATABASE qe_db TO postgres;
Note : Les tables seront auto-générées par SQLAlchemy au premier lancement du backend.🐍 3. Setup du Backend (FastAPI)Créer un environnement virtuel :Bashpython -m venv venv
source venv/bin/activate  # Sur Windows: venv\Scripts\activate
Installer les dépendances :Bashpip install fastapi uvicorn sqlalchemy psycopg2-binary python-multipart
Lancer le serveur :Bashpython -m uvicorn main:app --reload --port 8000
Vérification : Accédez à http://127.0.0.1:8000/docs pour voir l'interface Swagger.🚀 4. Setup du Frontend (Flutter)Configuration du projet :Placez-vous à la racine de votre dossier Flutter.Fichier pubspec.yaml :Vérifiez que ces dépendances sont présentes :YAMLdependencies:
  flutter:
    sdk: flutter
  http: ^1.1.0
  percent_indicator: ^4.2.3
  fl_chart: ^0.66.0
  file_picker: ^8.0.0
  http_parser: ^4.0.0
Configuration des Assets :Créez un dossier assets/ à la racine et placez-y votre fichier lang.json. Déclarez-le dans le pubspec.yaml :YAMLflutter:
  assets:
    - assets/lang.json
Installation et Lancement :Bashflutter pub get
flutter run -d chrome --web-renderer canvaskit
📁 5. Structure du ProjetPlaintext.
├── main.py              # Logique API, Modèles SQL, Simulateur
├── lib/
│   └── main.dart        # Dashboard Flutter (Stratégie + DORA)
├── assets/
│   └── lang.json        # Dictionnaire FR/EN
└── pubspec.yaml         # Dépendances Flutter
🛡️ 6. Maintenance & TroubleshootingRéinitialisation des donnéesSi vous changez la structure des tables (ex: ajout d'une colonne dans TestResult), il est conseillé de supprimer les tables existantes pour laisser SQLAlchemy les recréer :SQL-- Dans psql
DROP TABLE test_results, deployments, incidents;
Problèmes de CORSSi le Frontend ne parvient pas à contacter le Backend, vérifiez que le middleware CORS dans main.py autorise bien l'origine de votre application Flutter (généralement http://localhost:XXXXX).Erreurs de type (Dart)Si vous obtenez une erreur de type sur les graphiques, assurez-vous d'utiliser .cast<double>() lors de la transformation des listes JSON, car jsonDecode produit par défaut des listes de type dynamic.