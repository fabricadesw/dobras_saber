from pydantic import BaseModel, ConfigDict
from typing import Dict

class EstatisticasResponse(BaseModel):
    total_publicacoes: int
    publicacoes_por_status: Dict[str, int]
    total_projetos: int
    total_categorias: int
    total_usuarios: int
    usuarios_pendentes: int = 0
    total_produtos: int
    espaco_armazenamento_bytes: int
    espaco_armazenamento_mb: float

    model_config = ConfigDict(from_attributes=True)