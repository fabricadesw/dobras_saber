from typing import List, Optional
from fastapi import APIRouter, Depends, HTTPException, Query
from sqlalchemy.orm import Session

from app.db.database import get_db
from app.models.area_conhecimento import AreaConhecimento
from app.schemas.area_conhecimento import AreaDetalhe, AreaResponse

router = APIRouter()


@router.get("/", response_model=List[AreaResponse])
def listar_areas(
    pai: Optional[str] = Query(None, description="Código do item pai. Sem ele, lista as grandes áreas."),
    db: Session = Depends(get_db),
):
    """
    Lista um nível da tabela do CNPq (público).
    - sem `pai`: as 9 grandes áreas;
    - com `pai`: os filhos diretos daquele item (áreas, subáreas ou especialidades).
    """
    query = db.query(AreaConhecimento)
    if pai:
        query = query.filter(AreaConhecimento.codigo_pai == pai)
    else:
        query = query.filter(AreaConhecimento.nivel == 1)
    return query.order_by(AreaConhecimento.nome).all()


@router.get("/busca", response_model=List[AreaDetalhe])
def buscar_areas(
    q: str = Query(..., min_length=3, description="Parte do nome (mínimo 3 letras)"),
    limite: int = Query(20, ge=1, le=50),
    db: Session = Depends(get_db),
):
    """Busca itens de qualquer nível pelo nome, com o caminho completo de cada um."""
    return (
        db.query(AreaConhecimento)
        .filter(AreaConhecimento.nome.ilike(f"%{q}%"))
        .order_by(AreaConhecimento.nivel, AreaConhecimento.nome)
        .limit(limite)
        .all()
    )


@router.get("/{codigo}", response_model=AreaDetalhe)
def obter_area(codigo: str, db: Session = Depends(get_db)):
    """Um item da tabela, com o caminho desde a grande área."""
    area = db.query(AreaConhecimento).filter(AreaConhecimento.codigo == codigo).first()
    if not area:
        raise HTTPException(status_code=404, detail="Área do conhecimento não encontrada.")
    return area
