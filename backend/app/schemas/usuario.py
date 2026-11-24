from pydantic import BaseModel, ConfigDict, EmailStr, Field, field_validator
from typing import Optional
from datetime import datetime

from app.core.perfis import Perfil, StatusUsuario, normalizar_perfil, perfil_seguro


def _perfil_opcional(valor):
    return None if valor is None else normalizar_perfil(valor)


# Cadastro.
# - Público: perfil "estudante" (ativo na hora) ou "professor" (fica pendente
#   até o administrador aprovar). "administrador" não é aceito.
# - Feito pelo administrador: qualquer perfil, conta já ativa.
class UsuarioCreate(BaseModel):
    nome: str
    email: EmailStr
    senha: str
    perfil: Optional[Perfil] = None

    _normaliza = field_validator("perfil", mode="before")(_perfil_opcional)


# Atualização feita pelo administrador
class UsuarioUpdate(BaseModel):
    nome: Optional[str] = None
    email: Optional[EmailStr] = None
    perfil: Optional[Perfil] = None
    status: Optional[StatusUsuario] = None
    senha: Optional[str] = None

    _normaliza = field_validator("perfil", mode="before")(_perfil_opcional)


# Atualização do próprio perfil (qualquer usuário logado)
class UsuarioAutoUpdate(BaseModel):
    nome: Optional[str] = None
    senha: Optional[str] = None


# Resposta da API (sem a senha)
class UsuarioResponse(BaseModel):
    id: int
    nome: str
    email: EmailStr
    perfil: Perfil
    status: StatusUsuario
    data_criacao: Optional[datetime] = None

    model_config = ConfigDict(from_attributes=True)

    # Registros antigos ("bolsista", "admin"...) saem já padronizados; valores
    # desconhecidos saem como "estudante" em vez de quebrar a listagem.
    _normaliza = field_validator("perfil", mode="before")(perfil_seguro)

    @field_validator("status", mode="before")
    @classmethod
    def _status_seguro(cls, valor):
        return valor if valor in ("ativo", "inativo", "pendente") else "inativo"


# Schemas para recuperação e redefinição de senha
class EsqueciSenhaRequest(BaseModel):
    email: EmailStr

class RedefinirSenhaRequest(BaseModel):
    email: EmailStr
    token: str
    # Mesma regra do cadastro: pelo menos 6 caracteres
    nova_senha: str = Field(..., min_length=6)
