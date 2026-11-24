from typing import List

from fastapi import APIRouter
from pydantic import BaseModel

from app.core.tipos_produto import TIPOS_PRODUTO

router = APIRouter()


class TipoProdutoResponse(BaseModel):
    codigo: str
    nome: str
    definicao: str


@router.get("/", response_model=List[TipoProdutoResponse])
def listar_tipos_produto():
    """Tipos de produto (FORPROEX, 2007, Quadro 9, + "Material didático"). Público, na ordem de exibição."""
    return TIPOS_PRODUTO
