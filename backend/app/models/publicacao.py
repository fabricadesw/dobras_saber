from sqlalchemy import Column, Integer, String, Text, ForeignKey, DateTime
from sqlalchemy.orm import relationship
from datetime import datetime, timezone
from app.core.tipos_produto import nome_tipo_produto
from app.db.database import Base

class Publicacao(Base):
    __tablename__ = "publicacoes"

    id = Column(Integer, primary_key=True, index=True)
    titulo = Column(String, nullable=False)
    resumo = Column(String, nullable=True)
    conteudo = Column(Text, nullable=False)
    # Instruções de uso (opcional, D5): como aplicar o material — público, tempo, materiais, passo a passo
    instrucoes_uso = Column(Text, nullable=True)
    # Tipo de produto (RN-14, FORPROEX). Obrigatório em publicações novas e editadas;
    # publicações antigas ficam com None ("tipo de produto pendente") até serem editadas.
    tipo_produto = Column(String(40), nullable=True, index=True)

    @property
    def tipo_produto_nome(self):
        return nome_tipo_produto(self.tipo_produto)
    data_criacao = Column(DateTime, default=lambda: datetime.now(timezone.utc))

    # Workflow de Aprovação
    status = Column(String, default="rascunho", nullable=False)
    parecer_professor = Column(Text, nullable=True)

    # Arquivamento (RN-06): motivo obrigatório, visível só ao autor, professores e admin.
    # São limpos ao desarquivar.
    motivo_arquivamento = Column(Text, nullable=True)
    arquivado_em = Column(DateTime, nullable=True)

    # Autor (Foreign Key 1)
    autor_id = Column(Integer, ForeignKey("usuarios.id"), nullable=False)
    autor = relationship("Usuario", foreign_keys=[autor_id], back_populates="publicacoes")

    # Avaliador (Foreign Key 2)
    avaliador_id = Column(Integer, ForeignKey("usuarios.id"), nullable=True)
    avaliador = relationship("Usuario", foreign_keys=[avaliador_id])

    # Outros relacionamentos
    categoria_id = Column(Integer, ForeignKey("categorias.id"), nullable=True)
    categoria = relationship("Categoria", back_populates="publicacoes")

    projeto_id = Column(Integer, ForeignKey("projetos.id"), nullable=True)
    projeto = relationship("Projeto", back_populates="publicacoes")

    produtos = relationship("Produto", back_populates="publicacao", cascade="all, delete-orphan")