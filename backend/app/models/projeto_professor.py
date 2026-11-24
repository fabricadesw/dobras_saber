from sqlalchemy import Column, ForeignKey, Integer, String, UniqueConstraint
from sqlalchemy.orm import relationship

from app.core.perfis import PapelProjeto
from app.db.database import Base


class ProjetoProfessor(Base):
    """
    Equipe de professores de um projeto (RN-01).

    Cada projeto tem um Coordenador e zero ou mais Professores colaboradores.
    Só a equipe avalia as publicações do projeto; o coordenador (e o admin)
    edita o projeto e gerencia os colaboradores.
    """
    __tablename__ = "projeto_professores"
    __table_args__ = (UniqueConstraint("projeto_id", "usuario_id", name="uq_projeto_professor"),)

    id = Column(Integer, primary_key=True, index=True)
    projeto_id = Column(Integer, ForeignKey("projetos.id", ondelete="CASCADE"), nullable=False, index=True)
    usuario_id = Column(Integer, ForeignKey("usuarios.id"), nullable=False, index=True)
    papel = Column(String, nullable=False, default=PapelProjeto.COLABORADOR.value)

    projeto = relationship("Projeto", back_populates="equipe")
    usuario = relationship("Usuario")
