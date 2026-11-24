from pydantic import BaseModel, ConfigDict
from typing import Optional


class CategoriaResponse(BaseModel):
    """Tipo de projeto (lista fixa — R13). Não há esquemas de criação/alteração."""
    id: int
    nome: str
    descricao: Optional[str] = None

    model_config = ConfigDict(from_attributes=True)
