from datetime import datetime
from typing import List, Optional
from pydantic import BaseModel, ConfigDict, Field

from app.core.perfis import StatusProjeto
from app.schemas.area_conhecimento import AreaResumo
from app.schemas.categoria import CategoriaResponse

class ProfessorResumo(BaseModel):
    """Professor da equipe, como aparece nas rotas públicas (sem e-mail)."""
    id: int
    nome: str

    model_config = ConfigDict(from_attributes=True)


class MembroEquipeIn(BaseModel):
    """Professor a ser adicionado à equipe ou definido como coordenador."""
    usuario_id: int


class ProjetoBase(BaseModel):
    nome: str
    descricao: Optional[str] = None

class ProjetoCreate(ProjetoBase):
    status: Optional[StatusProjeto] = None
    # Classificação obrigatória
    categoria_id: int = Field(..., description="Tipo do projeto: Ensino, Pesquisa, Extensão ou Indissociável")
    area_codigo: str = Field(..., description="Código CNPq do último nível disponível (ex.: 10303022)")
    # Só o administrador informa: o professor que cria o projeto já é o coordenador.
    coordenador_id: Optional[int] = Field(None, description="Obrigatório quando o administrador cria o projeto")

class ProjetoUpdate(BaseModel):
    nome: Optional[str] = None
    descricao: Optional[str] = None
    status: Optional[StatusProjeto] = None
    categoria_id: Optional[int] = None
    area_codigo: Optional[str] = None

class ProjetoResponse(ProjetoBase):
    id: int
    status: Optional[str] = None
    # Obs.: a tabela "projetos" não possui data_criacao. O campo exigido aqui
    # fazia TODA a listagem de publicações retornar 500 quando alguma
    # publicação estava vinculada a um projeto.

    # Classificação (vazia em projetos antigos ainda não classificados)
    categoria_id: Optional[int] = None
    categoria: Optional[CategoriaResponse] = None
    area_codigo: Optional[str] = None
    area_caminho: List[AreaResumo] = []
    classificacao_completa: bool = False

    # Equipe (RN-01). Projetos antigos podem estar sem coordenador.
    coordenador: Optional[ProfessorResumo] = None
    colaboradores: List[ProfessorResumo] = []

    # Arquivamento (o status continua o mesmo; ao desarquivar ele volta a valer)
    arquivado: bool = False
    arquivado_em: Optional[datetime] = None

    model_config = ConfigDict(from_attributes=True)
