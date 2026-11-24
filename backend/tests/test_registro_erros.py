"""Registro de erros (RNF-08) e mensagem compreensível em erro interno (RNF-09)."""
import logging
from logging.handlers import RotatingFileHandler

import pytest
from fastapi import HTTPException
from fastapi.testclient import TestClient

from app.core import registro_erros
from app.core.config import settings
from main import MENSAGEM_ERRO_INTERNO, app


@pytest.fixture
def arquivo_log(tmp_path):
    """Registro apontado para uma pasta temporária durante o teste; depois volta ao normal."""
    caminho = registro_erros.configurar_registro(str(tmp_path), max_mb=1, arquivos=3)
    yield tmp_path / "erros.log"
    registro_erros.configurar_registro(settings.LOG_DIR, settings.LOG_MAX_MB, settings.LOG_ARQUIVOS)


@pytest.fixture
def rotas_de_erro():
    """Rotas só para o teste: uma que quebra e uma que devolve 403."""
    def quebra():
        raise RuntimeError("falha simulada no banco")

    def proibido():
        raise HTTPException(status_code=403, detail="Sem permissão")

    def resposta_503():
        raise HTTPException(status_code=503, detail="Serviço indisponível")

    antes = len(app.router.routes)
    app.add_api_route("/teste-erro/quebra", quebra, methods=["GET", "POST"])
    app.add_api_route("/teste-erro/proibido", proibido)
    app.add_api_route("/teste-erro/503", resposta_503)
    yield
    del app.router.routes[antes:]


def ler(arquivo):
    for h in registro_erros.logger.handlers:
        h.flush()
    return arquivo.read_text(encoding="utf-8") if arquivo.exists() else ""


def test_erro_inesperado_vira_500_com_mensagem_compreensivel(arquivo_log, rotas_de_erro):
    c = TestClient(app)
    res = c.get("/teste-erro/quebra")
    assert res.status_code == 500
    assert res.json() == {"detail": MENSAGEM_ERRO_INTERNO}


def test_erro_e_gravado_com_rota_e_rastro(arquivo_log, rotas_de_erro):
    TestClient(app).post("/teste-erro/quebra")
    texto = ler(arquivo_log)
    assert "POST /teste-erro/quebra" in texto
    assert "RuntimeError: falha simulada no banco" in texto
    assert "Traceback" in texto  # rastro completo para investigar


def test_nao_registra_token_nem_parametros_da_url(arquivo_log, rotas_de_erro):
    TestClient(app).get("/teste-erro/quebra?t=CHAVE-SECRETA-DO-LINK",
                        headers={"Authorization": "Bearer TOKEN-SECRETO"})
    texto = ler(arquivo_log)
    assert "GET /teste-erro/quebra" in texto
    assert "CHAVE-SECRETA-DO-LINK" not in texto
    assert "TOKEN-SECRETO" not in texto


def test_erros_esperados_nao_sao_registrados(arquivo_log, rotas_de_erro, client):
    c = TestClient(app)
    assert c.get("/teste-erro/proibido").status_code == 403
    assert c.get("/rota-que-nao-existe").status_code == 404
    assert client.get("/publicacoes/99999").status_code == 404
    assert ler(arquivo_log) == ""


def test_resposta_5xx_sem_excecao_tambem_e_registrada(arquivo_log, rotas_de_erro):
    assert TestClient(app).get("/teste-erro/503").status_code == 503
    assert "Resposta 503 em GET /teste-erro/503" in ler(arquivo_log)


def test_rotacao_configurada(tmp_path):
    registro_erros.configurar_registro(str(tmp_path), max_mb=2, arquivos=4)
    try:
        handlers = registro_erros.logger.handlers
        assert len(handlers) == 1  # chamar de novo não duplica (uvicorn --reload)
        h = handlers[0]
        assert isinstance(h, RotatingFileHandler)
        assert h.maxBytes == 2 * 1024 * 1024 and h.backupCount == 4
        assert registro_erros.logger.level == logging.ERROR
    finally:
        registro_erros.configurar_registro(settings.LOG_DIR, settings.LOG_MAX_MB, settings.LOG_ARQUIVOS)
