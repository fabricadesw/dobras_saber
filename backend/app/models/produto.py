from sqlalchemy import Column, Integer, String, ForeignKey, DateTime
from sqlalchemy.orm import relationship
from datetime import datetime, timezone
from app.db.database import Base

class Produto(Base):
    __tablename__ = "produtos"

    id = Column(Integer, primary_key=True, index=True)
    nome_original = Column(String, nullable=False)    # ex: "Apostila_Algoritmos.pdf"
    nome_salvo = Column(String, nullable=False, unique=True) # ex: "uuid-gerado.pdf"
    caminho_arquivo = Column(String, nullable=False) # ex: "uploads/uuid-gerado.pdf"
    tipo_mime = Column(String, nullable=True)         # ex: "application/pdf" ou "application/zip"
    tamanho_bytes = Column(Integer, nullable=True)
    data_upload = Column(DateTime, default=lambda: datetime.now(timezone.utc))
    # RN-08 (19/11): quando quem enviou aceitou a declaração de autorização de divulgação.
    # Vazio nos arquivos enviados antes da regra ("aceite não registrado").
    autorizacao_divulgacao_em = Column(DateTime, nullable=True)

    # Relacionamento N:1 com Publicacao
    publicacao_id = Column(Integer, ForeignKey("publicacoes.id", ondelete="CASCADE"), nullable=False)
    publicacao = relationship("Publicacao", back_populates="produtos")