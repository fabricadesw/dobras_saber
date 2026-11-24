from typing import Optional
import jwt
from fastapi import Depends, HTTPException, status
from fastapi.security import OAuth2PasswordBearer
from sqlalchemy.orm import Session

from app.core.config import settings
from app.core.perfis import Perfil, StatusUsuario
from app.db.database import get_db
from app.models.usuario import Usuario
from app.schemas.auth import TokenData

# URL de obtenção do token JWT para o Swagger UI
oauth2_scheme = OAuth2PasswordBearer(tokenUrl="/auth/login")
# Mesma coisa, mas sem erro quando o token não vem (rotas públicas que mudam
# de comportamento se o usuário estiver logado)
oauth2_scheme_opcional = OAuth2PasswordBearer(tokenUrl="/auth/login", auto_error=False)


def _usuario_do_token(token: str, db: Session) -> Optional[Usuario]:
    try:
        payload = jwt.decode(token, settings.SECRET_KEY, algorithms=[settings.ALGORITHM])
    except jwt.PyJWTError:
        return None
    email = payload.get("sub")
    if not email:
        return None
    token_data = TokenData(email=email)
    return db.query(Usuario).filter(Usuario.email == token_data.email).first()


def obter_usuario_atual(
    token: str = Depends(oauth2_scheme),
    db: Session = Depends(get_db)
) -> Usuario:
    usuario = _usuario_do_token(token, db)
    if usuario is None:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Não foi possível validar as credenciais",
            headers={"WWW-Authenticate": "Bearer"},
        )

    if usuario.status == StatusUsuario.INATIVO.value:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Usuário inativo"
        )
    if usuario.status == StatusUsuario.PENDENTE.value:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Cadastro aguardando aprovação da administração."
        )

    return usuario


def obter_usuario_opcional(
    token: Optional[str] = Depends(oauth2_scheme_opcional),
    db: Session = Depends(get_db)
) -> Optional[Usuario]:
    """Retorna o usuário logado, ou None para visitantes (nunca lança 401)."""
    if not token:
        return None
    usuario = _usuario_do_token(token, db)
    if usuario is None or usuario.status != StatusUsuario.ATIVO.value:
        return None
    return usuario


def exigir_perfil(*perfis_permitidos: Perfil):
    """
    Dependência para controle de acesso baseado em perfil (RBAC).
    Uso: Depends(exigir_perfil(Perfil.ADMINISTRADOR, Perfil.PROFESSOR))
    """
    permitidos = set(perfis_permitidos)

    def verificador_perfil(usuario_atual: Usuario = Depends(obter_usuario_atual)) -> Usuario:
        if usuario_atual.perfil_enum not in permitidos:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="Você não tem permissão para realizar esta ação."
            )
        return usuario_atual

    return verificador_perfil


# Atalhos usados nas rotas
apenas_admin = exigir_perfil(Perfil.ADMINISTRADOR)
apenas_professor = exigir_perfil(Perfil.PROFESSOR)
admin_ou_professor = exigir_perfil(Perfil.ADMINISTRADOR, Perfil.PROFESSOR)
