from sqlalchemy import Column, DateTime, ForeignKey, Integer, String, Text
from sqlalchemy.orm import relationship
from app.core.perfis import PapelProjeto
from app.db.database import Base

class Projeto(Base):
    __tablename__ = "projetos"

    id = Column(Integer, primary_key=True, index=True)
    # O atributo Python se chama "nome" (igual aos schemas e ao Flutter),
    # mas a coluna no PostgreSQL continua "titulo" -> não precisa migrar o banco.
    nome = Column("titulo", String, nullable=False, index=True)
    descricao = Column(Text, nullable=True)
    status = Column(String, default="em_andamento")  # ex: em_andamento, concluido, cancelado

    # Arquivamento (independente do status): projeto arquivado fica congelado —
    # não é editado nem recebe publicações; as aprovadas continuam no catálogo.
    # Ao desarquivar, volta exatamente ao status que tinha.
    arquivado_em = Column(DateTime, nullable=True)

    # Classificação do projeto:
    # 1) tipo (categoria): Ensino, Pesquisa, Extensão ou Indissociável
    # 2) área do conhecimento do CNPq, sempre no último nível disponível
    # As colunas aceitam nulo só por causa de projetos antigos (classificação pendente);
    # a API exige as duas para criar ou editar.
    categoria_id = Column(Integer, ForeignKey("categorias.id"), nullable=True, index=True)
    area_codigo = Column(String(8), ForeignKey("areas_conhecimento.codigo"), nullable=True, index=True)

    categoria = relationship("Categoria", back_populates="projetos")
    area = relationship("AreaConhecimento")

    # Relacionamento de 1 para Muitos com Publicação
    publicacoes = relationship("Publicacao", back_populates="projeto")

    # Equipe: um coordenador + professores colaboradores (tabela projeto_professores).
    # Projetos antigos ficam sem equipe ("sem coordenador") até o admin definir.
    equipe = relationship("ProjetoProfessor", back_populates="projeto", cascade="all, delete-orphan")

    @property
    def arquivado(self) -> bool:
        return self.arquivado_em is not None

    @property
    def coordenador(self):
        for membro in self.equipe:
            if membro.papel == PapelProjeto.COORDENADOR.value:
                return membro.usuario
        return None

    @property
    def colaboradores(self):
        membros = [m.usuario for m in self.equipe if m.papel == PapelProjeto.COLABORADOR.value]
        return sorted(membros, key=lambda u: (u.nome or "").lower())

    @property
    def tem_coordenador(self) -> bool:
        return self.coordenador is not None

    def membro(self, usuario_id: int):
        """Vínculo do professor com o projeto (ou None se ele não for da equipe)."""
        for m in self.equipe:
            if m.usuario_id == usuario_id:
                return m
        return None

    @property
    def area_caminho(self):
        return self.area.caminho if self.area is not None else []

    @property
    def classificacao_completa(self) -> bool:
        return self.categoria_id is not None and self.area is not None and bool(self.area.folha)


# Registra o modelo da equipe junto com o Projeto (scripts que importam só o
# Projeto também precisam dele para o relacionamento "equipe" funcionar).
from app.models.projeto_professor import ProjetoProfessor  # noqa: E402,F401
