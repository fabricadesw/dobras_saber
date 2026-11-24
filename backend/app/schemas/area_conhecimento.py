from typing import List, Optional
from pydantic import BaseModel, ConfigDict


class AreaResumo(BaseModel):
    codigo: str
    nome: str
    nivel: int
    nome_nivel: str

    model_config = ConfigDict(from_attributes=True)


class AreaResponse(AreaResumo):
    codigo_pai: Optional[str] = None
    folha: bool


class AreaDetalhe(AreaResponse):
    caminho: List[AreaResumo] = []
