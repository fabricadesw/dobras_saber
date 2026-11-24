from pydantic import BaseModel, ConfigDict, EmailStr, Field, field_validator
from datetime import datetime
from typing import Optional, List
from app.schemas.usuario import UsuarioResponse
from app.schemas.categoria import CategoriaResponse
from app.schemas.projeto import ProjetoResponse
from app.schemas.produto import ProdutoResponse
from app.core.tipos_produto import validar_tipo_produto

LIMITE_INSTRUCOES = 5000


class AutorPublicacao(UsuarioResponse):
    """Autor como aparece numa publicação. O e-mail é opcional: nas respostas a visitantes
    (sem login) ele não é enviado — minimização de dados pessoais (LGPD)."""
    email: Optional[EmailStr] = None


def _instrucoes_ou_none(valor):
    """Texto só com espaços vira "sem instruções"."""
    if valor is None:
        return None
    valor = str(valor).strip()
    return valor or None


class PublicacaoCreate(BaseModel):
    titulo: str
    resumo: Optional[str] = None
    conteudo: str
    # Opcional (D5): como aplicar o material
    instrucoes_uso: Optional[str] = Field(None, max_length=LIMITE_INSTRUCOES)
    # Obrigatório (RN-14): código da lista GET /tipos-produto/
    tipo_produto: str
    # Obrigatório (RN-01). O tipo (categoria) e a área vêm do projeto.
    projeto_id: int
    # Mantido só por compatibilidade: é ignorado, o tipo é herdado do projeto.
    categoria_id: Optional[int] = None

    _limpar_instrucoes = field_validator("instrucoes_uso", mode="after")(_instrucoes_ou_none)
    _validar_tipo = field_validator("tipo_produto", mode="after")(validar_tipo_produto)

class PublicacaoUpdate(BaseModel):
    titulo: Optional[str] = None
    resumo: Optional[str] = None
    conteudo: Optional[str] = None
    # Enviar "" ou null apaga as instruções
    instrucoes_uso: Optional[str] = Field(None, max_length=LIMITE_INSTRUCOES)
    # Publicações antigas sem tipo precisam informá-lo ao serem editadas
    tipo_produto: Optional[str] = None
    projeto_id: Optional[int] = None
    # Ignorado: o tipo é herdado do projeto.
    categoria_id: Optional[int] = None

    _limpar_instrucoes = field_validator("instrucoes_uso", mode="after")(_instrucoes_ou_none)
    _validar_tipo = field_validator("tipo_produto", mode="after")(validar_tipo_produto)

# Arquivar uma publicação aprovada (RN-06): o motivo é obrigatório
class ArquivamentoPublicacao(BaseModel):
    motivo: str

# Schema para o professor avaliar a publicação
class AvaliacaoPublicacao(BaseModel):
    acao: str  # "aprovar" ou "devolver"
    parecer: Optional[str] = None  # Motivo da devolução ou comentário do professor

class PublicacaoResponse(BaseModel):
    id: int
    titulo: str
    resumo: Optional[str] = None
    conteudo: str
    instrucoes_uso: Optional[str] = None
    tipo_produto: Optional[str] = None        # None = "tipo de produto pendente" (publicação antiga)
    tipo_produto_nome: Optional[str] = None
    status: str
    parecer_professor: Optional[str] = None
    # Arquivamento: o motivo segue a mesma regra de visibilidade do parecer
    motivo_arquivamento: Optional[str] = None
    arquivado_em: Optional[datetime] = None
    data_criacao: datetime
    autor_id: int
    autor: AutorPublicacao
    avaliador_id: Optional[int] = None
    categoria_id: Optional[int] = None
    categoria: Optional[CategoriaResponse] = None
    projeto_id: Optional[int] = None
    projeto: Optional[ProjetoResponse] = None
    produtos: List[ProdutoResponse] = []

    model_config = ConfigDict(from_attributes=True)