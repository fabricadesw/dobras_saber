from sqlalchemy import create_engine
from sqlalchemy.orm import declarative_base, sessionmaker
from app.core.config import settings

# Cria o motor de ligação ao banco de dados
engine = create_engine(settings.DATABASE_URL)

# Fábrica de sessões para executar as queries
SessionLocal = sessionmaker(autocommit=False, autoflush=False, bind=engine)

# Classe base para os nossos modelos (tabelas)
Base = declarative_base()

# Dependência para injetar a sessão do banco de dados nas rotas
def get_db():
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()