import bcrypt
import jwt
from datetime import datetime, timedelta, timezone
from typing import Optional

from app.core.config import settings  # Importa as configurações centralizadas do .env


def gerar_hash_senha(senha: str) -> str:
    """Transforma a senha em texto puro em um hash seguro usando bcrypt diretamente."""
    senha_bytes = senha.encode('utf-8')
    sal = bcrypt.gensalt()
    return bcrypt.hashpw(senha_bytes, sal).decode('utf-8')


# Alias para garantir compatibilidade com as fixtures do conftest.py
obter_hash_senha = gerar_hash_senha


def verificar_senha(senha_plana: str, senha_hash: str) -> bool:
    """Verifica se a senha informada corresponde ao hash salvo."""
    return bcrypt.checkpw(senha_plana.encode('utf-8'), senha_hash.encode('utf-8'))


def criar_token_acesso(dados: dict, tempo_expiracao: Optional[timedelta] = None) -> str:
    """Gera um JWT assinado contendo os dados do usuário e data de expiração."""
    para_codificar = dados.copy()
    
    if tempo_expiracao:
        expira = datetime.now(timezone.utc) + tempo_expiracao
    else:
        expira = datetime.now(timezone.utc) + timedelta(minutes=settings.ACCESS_TOKEN_EXPIRE_MINUTES)
        
    para_codificar.update({"exp": expira})
    token_jwt = jwt.encode(para_codificar, settings.SECRET_KEY, algorithm=settings.ALGORITHM)
    return token_jwt