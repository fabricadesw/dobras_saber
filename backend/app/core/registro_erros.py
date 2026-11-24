"""
Registro de erros do backend (RNF-08).

Grava erros 500 e exceções inesperadas em LOG_DIR/erros.log, com rotação automática
(LOG_MAX_MB por arquivo, LOG_ARQUIVOS arquivos antigos guardados).

Nunca registra: senhas, tokens, corpo das requisições, parâmetros da URL (o link
temporário de download leva uma chave na URL) nem o IP de quem acessou (LGPD).
"""
import logging
import os
from logging.handlers import RotatingFileHandler

from fastapi import Request

NOME_LOGGER = "dobras.erros"
NOME_ARQUIVO = "erros.log"

logger = logging.getLogger(NOME_LOGGER)


def configurar_registro(diretorio: str, max_mb: int = 1, arquivos: int = 5) -> str:
    """Prepara o arquivo de registro com rotação. Pode ser chamada mais de uma vez
    (o uvicorn --reload reimporta o main.py): o arquivo antigo é trocado, não duplicado.
    Devolve o caminho do arquivo."""
    os.makedirs(diretorio, exist_ok=True)
    caminho = os.path.join(diretorio, NOME_ARQUIVO)

    for h in list(logger.handlers):
        logger.removeHandler(h)
        h.close()

    handler = RotatingFileHandler(
        caminho,
        maxBytes=max(1, max_mb) * 1024 * 1024,
        backupCount=max(1, arquivos),
        encoding="utf-8",
        delay=True,  # o arquivo só é criado quando houver o primeiro erro
    )
    handler.setFormatter(logging.Formatter("%(asctime)s %(levelname)s %(message)s", "%Y-%m-%d %H:%M:%S"))
    logger.addHandler(handler)
    logger.setLevel(logging.ERROR)
    logger.propagate = False  # não repete no terminal do uvicorn
    return caminho


def registrar_excecao(request: Request, erro: BaseException) -> None:
    """Exceção não tratada: método, rota (sem a query string) e o rastro do erro."""
    logger.error("Exceção não tratada em %s %s: %s: %s",
                 request.method, request.url.path, type(erro).__name__, erro, exc_info=erro)


def registrar_resposta_500(request: Request, status_code: int) -> None:
    """Resposta 5xx devolvida pela própria rota (sem exceção)."""
    logger.error("Resposta %s em %s %s", status_code, request.method, request.url.path)
