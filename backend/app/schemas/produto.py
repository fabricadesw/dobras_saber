from pydantic import BaseModel, ConfigDict
from datetime import datetime
from typing import Optional

class ProdutoResponse(BaseModel):
    id: int
    nome_original: str
    caminho_arquivo: str
    tipo_mime: Optional[str] = None
    tamanho_bytes: Optional[int] = None
    data_upload: datetime
    publicacao_id: int
    # RN-08: data do aceite da declaração de autorização (null nos arquivos anteriores à regra)
    autorizacao_divulgacao_em: Optional[datetime] = None

    model_config = ConfigDict(from_attributes=True)