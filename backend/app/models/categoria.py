from sqlalchemy import Column, Integer, String, Text
from sqlalchemy.orm import relationship
from app.db.database import Base

class Categoria(Base):
    __tablename__ = "categorias"

    id = Column(Integer, primary_key=True, index=True)
    nome = Column(String, unique=True, nullable=False, index=True)
    descricao = Column(Text, nullable=True)

    # Relacionamento de 1 para Muitos com Publicação
    publicacoes = relationship("Publicacao", back_populates="categoria")

    # Projetos deste tipo (Ensino, Pesquisa, Extensão, Indissociável)
    projetos = relationship("Projeto", back_populates="categoria")    