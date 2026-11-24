from sqlalchemy import Column, Integer, String, DateTime
from sqlalchemy.orm import relationship, validates
from datetime import datetime, timezone
from app.db.database import Base
from app.core.perfis import Perfil, StatusUsuario, normalizar_perfil, perfil_seguro

class Usuario(Base):
    __tablename__ = "usuarios"

    id = Column(Integer, primary_key=True, index=True)
    nome = Column(String, nullable=False)
    email = Column(String, unique=True, index=True, nullable=False)
    senha_hash = Column(String, nullable=False)
    perfil = Column(String, default=Perfil.ESTUDANTE.value, nullable=False)
    status = Column(String, default=StatusUsuario.ATIVO.value, nullable=False)
    data_criacao = Column(DateTime, default=lambda: datetime.now(timezone.utc))

    # Especifica explicitamente que este relacionamento usa Publicacao.autor_id
    publicacoes = relationship("Publicacao", foreign_keys="Publicacao.autor_id", back_populates="autor")

    @validates("perfil")
    def _validar_perfil(self, _chave, valor):
        """Sempre grava o perfil no formato padronizado (ex.: 'bolsista' -> 'estudante')."""
        return normalizar_perfil(valor).value

    @property
    def perfil_enum(self) -> Perfil:
        """Perfil já normalizado, mesmo para registros antigos ainda não migrados."""
        return perfil_seguro(self.perfil)

    @property
    def is_admin(self) -> bool:
        return self.perfil_enum == Perfil.ADMINISTRADOR

    @property
    def is_professor(self) -> bool:
        return self.perfil_enum == Perfil.PROFESSOR
