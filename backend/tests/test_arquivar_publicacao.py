"""Arquivamento de publicação aprovada (RN-06) e exclusão (descartar = excluir)."""
import pytest

from tests.conftest import auth, _login

# RN-08: todo envio de arquivo leva o aceite da declaração de autorização de divulgação
DECLARACAO = {"declaracao_autorizacao": "true"}


def criar_projeto(client, token, classificacao, nome="Projeto"):
    res = client.post("/projetos/", json={"nome": nome, **classificacao}, headers=auth(token))
    assert res.status_code == 201, res.text
    return res.json()["id"]


def criar_pub(client, token, projeto_id, titulo="Pub"):
    res = client.post("/publicacoes/", json={"tipo_produto": "artigo", "titulo": titulo, "conteudo": "c", "projeto_id": projeto_id},
                      headers=auth(token))
    assert res.status_code == 201, res.text
    return res.json()["id"]


def aprovar(client, pub, token_estudante, token_professor):
    assert client.post(f"/publicacoes/{pub}/submeter", headers=auth(token_estudante)).status_code == 200
    res = client.post(f"/publicacoes/{pub}/avaliar", json={"acao": "aprovar"}, headers=auth(token_professor))
    assert res.status_code == 200, res.text


def arquivar(client, pub, token, motivo="Conteúdo desatualizado"):
    return client.post(f"/publicacoes/{pub}/arquivar", json={"motivo": motivo}, headers=auth(token))


@pytest.fixture
def aprovada(client, token_professor, token_estudante, classificacao):
    """(projeto_id, publicacao_id) de uma publicação aprovada num projeto do professor."""
    pid = criar_projeto(client, token_professor, classificacao)
    pub = criar_pub(client, token_estudante, pid, titulo="Aprovada")
    aprovar(client, pub, token_estudante, token_professor)
    return pid, pub


# ---------------------------------------------------------------------------
# Arquivar / desarquivar
# ---------------------------------------------------------------------------

def test_arquivar_tira_do_catalogo_e_desarquivar_devolve(client, token_professor, aprovada):
    _, pub = aprovada
    assert [p["id"] for p in client.get("/publicacoes/").json()] == [pub]

    res = arquivar(client, pub, token_professor)
    assert res.status_code == 200
    assert res.json()["status"] == "arquivado"
    assert res.json()["motivo_arquivamento"] == "Conteúdo desatualizado"
    assert res.json()["arquivado_em"] is not None

    assert client.get("/publicacoes/").json() == []                # fora do catálogo
    assert client.get(f"/publicacoes/{pub}").status_code == 404     # visitante não vê

    res = client.post(f"/publicacoes/{pub}/desarquivar", headers=auth(token_professor))
    assert res.status_code == 200
    assert res.json()["status"] == "aprovado" and res.json()["motivo_arquivamento"] is None
    assert [p["id"] for p in client.get("/publicacoes/").json()] == [pub]


def test_motivo_obrigatorio_e_so_aprovadas(client, token_professor, token_estudante, aprovada):
    pid, pub = aprovada
    assert arquivar(client, pub, token_professor, motivo="   ").status_code == 400
    assert client.post(f"/publicacoes/{pub}/arquivar", json={}, headers=auth(token_professor)).status_code == 422

    rascunho = criar_pub(client, token_estudante, pid, titulo="Rascunho")
    res = arquivar(client, rascunho, token_professor)
    assert res.status_code == 400 and "aprovadas" in res.json()["detail"]

    assert client.post(f"/publicacoes/{pub}/desarquivar", headers=auth(token_professor)).status_code == 400


def test_quem_pode_arquivar(client, token_admin, token_professor, token_estudante, criar_usuario, aprovada):
    _, pub = aprovada
    criar_usuario("Prof de Fora", "fora@teste.com", "senha123", "professor")
    fora = _login(client, "fora@teste.com")

    assert arquivar(client, pub, token_estudante).status_code == 403   # nem o autor
    assert arquivar(client, pub, fora).status_code == 403              # professor fora da equipe
    assert arquivar(client, pub, token_admin).status_code == 200       # admin pode
    assert client.post(f"/publicacoes/{pub}/desarquivar", headers=auth(fora)).status_code == 403
    assert client.post(f"/publicacoes/{pub}/desarquivar", headers=auth(token_admin)).status_code == 200


def test_motivo_visivel_so_para_autor_e_gestores(client, token_professor, token_estudante, token_estudante2,
                                                  token_admin, aprovada):
    _, pub = aprovada
    arquivar(client, pub, token_professor)

    autor = client.get(f"/publicacoes/{pub}", headers=auth(token_estudante)).json()
    assert autor["status"] == "arquivado" and autor["motivo_arquivamento"] == "Conteúdo desatualizado"
    assert client.get(f"/publicacoes/{pub}", headers=auth(token_admin)).json()["motivo_arquivamento"]
    # Outro estudante nem enxerga a publicação arquivada
    assert client.get(f"/publicacoes/{pub}", headers=auth(token_estudante2)).status_code == 404

    # Aparece nas listas internas com o filtro de status
    minhas = client.get("/publicacoes/minhas?status=arquivado", headers=auth(token_estudante)).json()
    assert [p["id"] for p in minhas] == [pub]
    gestao = client.get("/publicacoes/gestao?status=arquivado", headers=auth(token_admin)).json()
    assert [p["id"] for p in gestao] == [pub]


def test_publicacao_arquivada_fica_congelada(client, token_professor, token_admin, token_estudante, aprovada):
    _, pub = aprovada
    arquivar(client, pub, token_professor)
    for token in (token_professor, token_admin, token_estudante):
        assert client.put(f"/publicacoes/{pub}", json={"titulo": "X"}, headers=auth(token)).status_code == 403
        assert client.delete(f"/publicacoes/{pub}", headers=auth(token)).status_code == 403
        res = client.post(f"/publicacoes/{pub}/produtos/", data=DECLARACAO, files={"arquivo": ("a.pdf", b"%PDF-1", "application/pdf")},
                          headers=auth(token))
        assert res.status_code == 403
    assert client.post(f"/publicacoes/{pub}/submeter", headers=auth(token_estudante)).status_code == 400


def test_projeto_arquivado_bloqueia_arquivar_publicacao(client, token_professor, token_admin, aprovada):
    pid, pub = aprovada
    client.post(f"/projetos/{pid}/arquivar", headers=auth(token_professor))
    res = arquivar(client, pub, token_admin)
    assert res.status_code == 409 and "projeto" in res.json()["detail"]


def test_dashboard_conta_arquivadas(client, token_professor, aprovada):
    _, pub = aprovada
    arquivar(client, pub, token_professor)
    stats = client.get("/dashboard/estatisticas", headers=auth(token_professor)).json()
    assert stats["publicacoes_por_status"]["arquivado"] == 1
    assert stats["publicacoes_por_status"]["aprovado"] == 0


# ---------------------------------------------------------------------------
# Excluir (descartar = excluir, sem registro)
# ---------------------------------------------------------------------------

def test_aluno_exclui_rascunho_e_em_correcao_mas_nao_enviada_nem_aprovada(
        client, token_professor, token_estudante, classificacao):
    pid = criar_projeto(client, token_professor, classificacao)
    h = auth(token_estudante)

    rascunho = criar_pub(client, token_estudante, pid, titulo="R")
    assert client.delete(f"/publicacoes/{rascunho}", headers=h).status_code == 200

    devolvida = criar_pub(client, token_estudante, pid, titulo="D")
    client.post(f"/publicacoes/{devolvida}/submeter", headers=h)
    client.post(f"/publicacoes/{devolvida}/avaliar", json={"acao": "devolver", "parecer": "Ajustar"},
                headers=auth(token_professor))
    assert client.delete(f"/publicacoes/{devolvida}", headers=h).status_code == 200

    enviada = criar_pub(client, token_estudante, pid, titulo="E")
    client.post(f"/publicacoes/{enviada}/submeter", headers=h)
    assert client.delete(f"/publicacoes/{enviada}", headers=h).status_code == 403

    aprovada = criar_pub(client, token_estudante, pid, titulo="A")
    aprovar(client, aprovada, token_estudante, token_professor)
    assert client.delete(f"/publicacoes/{aprovada}", headers=h).status_code == 403


def test_professor_da_equipe_e_admin_excluem_aprovada(client, token_professor, token_admin, token_estudante,
                                                      classificacao):
    pid = criar_projeto(client, token_professor, classificacao)
    a = criar_pub(client, token_estudante, pid, titulo="A")
    b = criar_pub(client, token_estudante, pid, titulo="B")
    aprovar(client, a, token_estudante, token_professor)
    aprovar(client, b, token_estudante, token_professor)

    assert client.delete(f"/publicacoes/{a}", headers=auth(token_professor)).status_code == 200
    assert client.delete(f"/publicacoes/{b}", headers=auth(token_admin)).status_code == 200
    # Excluída de vez: não sobra registro
    assert client.get(f"/publicacoes/{a}", headers=auth(token_admin)).status_code == 404


def test_migracao_cria_colunas_de_arquivamento_em_publicacoes():
    from sqlalchemy import create_engine, inspect, text
    from app.db.migracoes import adicionar_colunas_publicacao

    engine = create_engine("sqlite:///:memory:")
    with engine.begin() as conn:
        conn.execute(text("CREATE TABLE publicacoes (id INTEGER PRIMARY KEY, titulo VARCHAR, status VARCHAR)"))
        conn.execute(text("INSERT INTO publicacoes (titulo, status) VALUES ('Antiga', 'aprovado')"))
    assert adicionar_colunas_publicacao(engine) == ["motivo_arquivamento", "arquivado_em", "instrucoes_uso", "tipo_produto"]
    assert adicionar_colunas_publicacao(engine) == []  # idempotente
    with engine.connect() as conn:
        assert conn.execute(text("SELECT titulo, status, motivo_arquivamento FROM publicacoes")).fetchall() \
            == [("Antiga", "aprovado", None)]
