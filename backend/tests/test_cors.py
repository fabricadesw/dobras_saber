"""CORS restrito por configuração (RNF-03): só origens autorizadas recebem permissão do navegador.

Os testes usam os valores PADRÃO do config.py (sem ler o .env da máquina), para que o
resultado não dependa de como cada computador está configurado.
"""
from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from fastapi.testclient import TestClient

from app.core.config import Settings, settings
from main import app as app_real


def app_com_cors(cfg: Settings) -> TestClient:
    """App mínimo com o CORS montado exatamente como no main.py."""
    app = FastAPI()
    app.add_middleware(CORSMiddleware, allow_origins=cfg.BACKEND_CORS_ORIGINS,
                       allow_origin_regex=cfg.BACKEND_CORS_ORIGIN_REGEX or None,
                       allow_credentials=False, allow_methods=["*"], allow_headers=["*"])

    @app.get("/")
    def raiz():
        return {"ok": True}

    return TestClient(app)


def preflight(client, origem):
    return client.options("/", headers={
        "Origin": origem,
        "Access-Control-Request-Method": "GET",
        "Access-Control-Request-Headers": "Authorization",
    })


def test_main_usa_a_configuracao_e_nao_o_curinga():
    cors = [m for m in app_real.user_middleware if m.cls is CORSMiddleware]
    assert len(cors) == 1
    opcoes = cors[0].kwargs
    assert opcoes["allow_origins"] == settings.BACKEND_CORS_ORIGINS
    assert opcoes["allow_origin_regex"] == (settings.BACKEND_CORS_ORIGIN_REGEX or None)
    assert opcoes["allow_credentials"] is False


def test_padrao_aceita_localhost_em_qualquer_porta():
    """flutter run -d chrome usa uma porta diferente a cada vez."""
    c = app_com_cors(Settings(_env_file=None))
    for origem in ("http://localhost:40075", "http://127.0.0.1:5173", "http://localhost"):
        res = c.get("/", headers={"Origin": origem})
        assert res.headers.get("access-control-allow-origin") == origem, origem
        assert preflight(c, origem).status_code == 200


def test_padrao_recusa_site_estranho_e_nao_usa_curinga():
    cfg = Settings(_env_file=None)
    assert "*" not in cfg.BACKEND_CORS_ORIGINS
    c = app_com_cors(cfg)
    origem = "https://site-malicioso.example"
    assert "access-control-allow-origin" not in c.get("/", headers={"Origin": origem}).headers
    assert preflight(c, origem).status_code == 400
    # Também não libera cookies
    assert "access-control-allow-credentials" not in c.get("/", headers={"Origin": "http://localhost:1"}).headers


def test_configuracao_de_producao_pelo_env(monkeypatch):
    """Em produção: só a origem publicada, sem o padrão de localhost."""
    monkeypatch.setenv("BACKEND_CORS_ORIGINS", '["https://dobras.osorio.ifrs.edu.br"]')
    monkeypatch.setenv("BACKEND_CORS_ORIGIN_REGEX", "")
    cfg = Settings(_env_file=None)
    c = app_com_cors(cfg)
    ok = c.get("/", headers={"Origin": "https://dobras.osorio.ifrs.edu.br"})
    assert ok.headers.get("access-control-allow-origin") == "https://dobras.osorio.ifrs.edu.br"
    fora = c.get("/", headers={"Origin": "http://localhost:40075"})
    assert "access-control-allow-origin" not in fora.headers
