"""RN-08: o envio de arquivo exige a declaração de autorização de divulgação, e a data do aceite fica gravada."""
from datetime import datetime

import pytest

from tests.conftest import auth
from tests.test_permissoes import aprovar, criar_pub

DECLARACAO = {"declaracao_autorizacao": "true"}
ARQUIVO = {"arquivo": ("material.pdf", b"%PDF-1.4 conteudo", "application/pdf")}


@pytest.fixture
def uploads_tmp(tmp_path, monkeypatch):
    """Grava os uploads dos testes numa pasta temporária."""
    from app.core.config import settings
    monkeypatch.setattr(settings, "UPLOADS_DIR", str(tmp_path))
    return tmp_path


@pytest.mark.parametrize("dados", [{}, {"declaracao_autorizacao": "false"}])
def test_sem_declaracao_recusa_e_nao_grava(client, token_estudante, uploads_tmp, dados):
    pub = criar_pub(client, token_estudante)
    res = client.post(f"/publicacoes/{pub}/produtos/", data=dados, files=ARQUIVO, headers=auth(token_estudante))
    assert res.status_code == 400
    assert "declaração de autorização" in res.json()["detail"]
    assert list(uploads_tmp.iterdir()) == []  # nada foi gravado


def test_com_declaracao_grava_a_data_do_aceite(client, token_estudante, uploads_tmp, db_session):
    from app.models.produto import Produto

    antes = datetime.utcnow()
    pub = criar_pub(client, token_estudante)
    res = client.post(f"/publicacoes/{pub}/produtos/", data=DECLARACAO, files=ARQUIVO, headers=auth(token_estudante))
    assert res.status_code == 201, res.text

    corpo = res.json()
    assert corpo["autorizacao_divulgacao_em"] is not None
    produto = db_session.get(Produto, corpo["id"])
    assert produto.autorizacao_divulgacao_em is not None
    assert produto.autorizacao_divulgacao_em.replace(tzinfo=None) >= antes.replace(microsecond=0)


def test_data_do_aceite_aparece_no_detalhe(client, token_estudante, token_professor, uploads_tmp):
    pub = criar_pub(client, token_estudante)
    client.post(f"/publicacoes/{pub}/produtos/", data=DECLARACAO, files=ARQUIVO, headers=auth(token_estudante))
    aprovar(client, pub, token_estudante, token_professor)

    produtos = client.get(f"/publicacoes/{pub}").json()["produtos"]
    assert len(produtos) == 1
    assert produtos[0]["autorizacao_divulgacao_em"] is not None


def test_arquivo_anterior_a_regra_continua_aparecendo(client, token_estudante, token_professor, uploads_tmp, db_session):
    """Arquivos enviados antes da RN-08 ficam sem data ("aceite não registrado") e continuam no detalhe."""
    from app.models.produto import Produto

    pub = criar_pub(client, token_estudante)
    db_session.add(Produto(nome_original="antigo.pdf", nome_salvo="antigo-uuid.pdf",
                           caminho_arquivo="/static/uploads/antigo-uuid.pdf", tamanho_bytes=10, publicacao_id=pub))
    db_session.commit()
    aprovar(client, pub, token_estudante, token_professor)

    produtos = client.get(f"/publicacoes/{pub}").json()["produtos"]
    assert [p["nome_original"] for p in produtos] == ["antigo.pdf"]
    assert produtos[0]["autorizacao_divulgacao_em"] is None
