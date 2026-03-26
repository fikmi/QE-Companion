from sqlalchemy import Column, Integer, String, DateTime, Boolean, ForeignKey, Table
from sqlalchemy.orm import relationship
from database import Base
from datetime import datetime

# Table de liaison Utilisateurs <-> Projets
user_projects = Table('user_projects', Base.metadata,
    Column('user_id', ForeignKey('users.id'), primary_key=True),
    Column('project_id', ForeignKey('projects.id'), primary_key=True)
)

class User(Base):
    __tablename__ = "users"

    id = Column(Integer, primary_key=True, index=True)
    email = Column(String, unique=True, index=True)
    user_id = Column(String, unique=True, index=True)  # <-- AJOUT : Matricule/Identifiant QE
    full_name = Column(String)
    role = Column(String, default="Quality Engineer")
    otp_code = Column(String, nullable=True)

class Project(Base):
    __tablename__ = "projects"
    id = Column(Integer, primary_key=True)
    name = Column(String, unique=True)

class TmmiQuestion(Base):
    __tablename__ = "tmmi_questions"
    id = Column(Integer, primary_key=True)
    level = Column(Integer)
    goal = Column(String)
    practice = Column(String)

class TmmiAssessment(Base):
    __tablename__ = "tmmi_assessments"
    id = Column(Integer, primary_key=True)
    project_id = Column(Integer, ForeignKey("projects.id"))
    question_id = Column(Integer, ForeignKey("tmmi_questions.id"))
    status = Column(Boolean, default=False)
    updated_at = Column(DateTime, default=datetime.utcnow)