from fastapi import FastAPI, Depends, Body, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from sqlalchemy.orm import Session
from database import engine, Base, get_db
import models, jwt, secrets, random
import json
import os

# Création automatique des tables dans la base de données
Base.metadata.create_all(bind=engine)

app = FastAPI()

# Configuration CORS pour autoriser Flutter (Web et Mobile)
app.add_middleware(
    CORSMiddleware, 
    allow_origins=["*"], 
    allow_methods=["*"], 
    allow_headers=["*"]
)

SECRET_KEY = "QE_GOLDEN_KEY"

# --- AUTHENTIFICATION ---
@app.post("/api/auth/request-otp")
def request_otp(data: dict = Body(...), db: Session = Depends(get_db)):
    email = data.get("identifier")
    # Génération d'un code à 6 chiffres
    otp = "".join([str(secrets.randbelow(10)) for _ in range(6)])
    user = db.query(models.User).filter(models.User.email == email).first()
    if not user:
        user = models.User(email=email, full_name="QE Expert")
        db.add(user)
    user.otp_code = otp
    db.commit()
    print(f"🔑 OTP pour {email} : {otp}")
    return {"status": "ok"}

@app.post("/api/auth/verify-otp")
def verify_otp(data: dict = Body(...), db: Session = Depends(get_db)):
    user = db.query(models.User).filter(
        models.User.email == data['identifier'], 
        models.User.otp_code == data['code']
    ).first()
    if user:
        # Encodage du token JWT
        token = jwt.encode({"u": user.id}, SECRET_KEY, algorithm="HS256")
        return {"token": token, "user": {"id": user.id, "name": user.full_name, "role": user.role}}
    raise HTTPException(status_code=401, detail="Code invalide")

# --- DASHBOARD (DORA & PYRAMID) ---
@app.get("/api/dashboard/{project_id}")
def get_dashboard(project_id: int):
    # Simulation de données dynamiques pour le dashboard
    return {
        "coverage": f"{random.randint(70, 95)}%",
        "pyramid": {
            "real": {"unit": random.randint(40, 60), "int": 25, "ui": 15},
            "target": {"unit": 60, "int": 30, "ui": 10}
        },
        "dora": {
            "freq": str(random.randint(5, 25)),
            "cfr": f"{random.randint(2, 10)}%",
            "mttr": f"{random.randint(20, 60)}m"
        },
        "trends": [random.randint(10, 40) for _ in range(7)]
    }

# --- TMMI (REFERENTIEL ET SCORES) ---
@app.get("/api/tmmi/questions/{level}/{project_id}")
def get_tmmi_status(level: int, project_id: int, db: Session = Depends(get_db)):
    all_qs = db.query(models.TmmiQuestion).filter(models.TmmiQuestion.level == level).all()
    assessments = db.query(models.TmmiAssessment).filter(models.TmmiAssessment.project_id == project_id).all()
    status_map = {a.question_id: a.status for a in assessments}
    
    return [{
        "id": q.id, "goal": q.goal, "practice": q.practice,
        "is_completed": status_map.get(q.id, False)
    } for q in all_qs]

@app.post("/api/tmmi/assess")
def save_tmmi(data: dict = Body(...), db: Session = Depends(get_db)):
    item = db.query(models.TmmiAssessment).filter(
        models.TmmiAssessment.project_id == data['project_id'],
        models.TmmiAssessment.question_id == data['question_id']
    ).first()
    if item: 
        item.status = data['completed']
    else:
        db.add(models.TmmiAssessment(
            project_id=data['project_id'], 
            question_id=data['question_id'], 
            status=data['completed']
        ))
    db.commit()
    return {"status": "ok"}

@app.get("/api/tmmi/score/{project_id}")
def get_scores(project_id: int, db: Session = Depends(get_db)):
    scores = []
    for l in [2, 3, 4, 5]:
        total = db.query(models.TmmiQuestion).filter(models.TmmiQuestion.level == l).count()
        done = db.query(models.TmmiAssessment).join(models.TmmiQuestion).filter(
            models.TmmiAssessment.project_id == project_id, 
            models.TmmiQuestion.level == l, 
            models.TmmiAssessment.status == True
        ).count()
        scores.append({"level": l, "percentage": int((done/total)*100) if total > 0 else 0})
    return scores

# --- SUPPORT (DOCUMENTATION QE) ---
@app.get("/api/support/content")
def get_support_content():
    file_path = "support.json"
    if os.path.exists(file_path):
        with open(file_path, "r", encoding="utf-8") as f:
            return json.load(f)
    return []

# --- QUIZ (CHALLENGE QE) ---
@app.get("/api/quiz/questions")
def get_quiz():
    file_path = "quiz.json"
    if os.path.exists(file_path):
        with open(file_path, "r", encoding="utf-8") as f:
            all_questions = json.load(f)
            # Mélange aléatoire des questions pour chaque session
            random.shuffle(all_questions)
            # Retourne les 10 premières questions après mélange
            return all_questions[:10]
    return []

# --- INITIALISATION (SEED) ---
@app.post("/api/simulate")
def seed(db: Session = Depends(get_db)):
    # Création d'un projet par défaut
    if db.query(models.Project).count() == 0:
        db.add(models.Project(name="Release Titan V2"))
    
    # Création du référentiel TMMi de base
    if db.query(models.TmmiQuestion).count() == 0:
        q_list = [
            (2, "Policy", "Politique de test définie et publiée"),
            (2, "Planning", "Une stratégie de test est établie par projet"),
            (3, "Organization", "Processus de test standardisé au niveau organisation"),
            (4, "Measurement", "Métriques de qualité quantifiées et analysées")
        ]
        for l, g, p in q_list: 
            db.add(models.TmmiQuestion(level=l, goal=g, practice=p))
    
    db.commit()
    return {"message": "Database Seeded Successfully"}