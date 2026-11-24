"""
Tipos de projeto (categorias) — somente leitura (R13, 22/11/2026).

Ensino, Pesquisa, Extensão e Indissociável são fixos (`app/core/tipos_projeto.py`): não há rotas para
criar, alterar ou excluir. A tabela é sincronizada com a lista oficial ao iniciar o backend.
"""
from typing import List
from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session

from app.core.tipos_projeto import ordem_de_exibicao
from app.db.database import get_db
from app.models.categoria import Categoria
from app.schemas.categoria import CategoriaResponse

router = APIRouter()


@router.get("/", response_model=List[CategoriaResponse])
def listar_categorias(db: Session = Depends(get_db)):
    """Lista os tipos de projeto na ordem oficial: Ensino, Pesquisa, Extensão, Indissociável."""
    return sorted(db.query(Categoria).all(), key=lambda c: (ordem_de_exibicao(c.nome), c.nome))


@router.get("/{categoria_id}", response_model=CategoriaResponse)
def obter_categoria(categoria_id: int, db: Session = Depends(get_db)):
    """Obtém um tipo de projeto pelo ID."""
    cat = db.query(Categoria).filter(Categoria.id == categoria_id).first()
    if not cat:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Categoria não encontrada."
        )
    return cat
