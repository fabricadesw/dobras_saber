"""Campo opcional "Instruções de uso" da publicação (decisão D5)."""
import pytest

from app.schemas.publicacao import LIMITE_INSTRUCOES
from tests.conftest import auth

INSTRUCOES = "Aplicar em turmas do 1º ano, em 2 aulas. Imprimir a folha de atividades. Passo 1: ..."


@pytest.fixture
def projeto_id(client, token_professor, classificacao):
    res = client.post("/projetos/", json={"nome": "MATEC", **classificacao}, headers=auth(token_professor))
    assert res.status_code == 201, res.text
    return res.json()["id"]


def criar(client, token, projeto_id, **extra):
    res = client.post("/publicacoes/", json={"tipo_produto": "artigo", "titulo": "Jogo das Frações", "conteudo": "Material",
                                             "projeto_id": projeto_id, **extra}, headers=auth(token))
    return res


def test_criar_com_instrucoes_e_ver_no_detalhe(client, token_estudante, projeto_id):
    res = criar(client, token_estudante, projeto_id, instrucoes_uso=INSTRUCOES)
    assert res.status_code == 201
    pub = res.json()["id"]
    assert client.get(f"/publicacoes/{pub}", headers=auth(token_estudante)).json()["instrucoes_uso"] == INSTRUCOES


def test_campo_e_opcional(client, token_estudante, projeto_id):
    res = criar(client, token_estudante, projeto_id)
    assert res.status_code == 201
    assert res.json()["instrucoes_uso"] is None
    # Só espaços também vira "sem instruções"
    assert criar(client, token_estudante, projeto_id, instrucoes_uso="   ").json()["instrucoes_uso"] is None


def test_editar_e_apagar_instrucoes(client, token_estudante, projeto_id):
    pub = criar(client, token_estudante, projeto_id).json()["id"]
    h = auth(token_estudante)
    res = client.put(f"/publicacoes/{pub}", json={"instrucoes_uso": "  Novas instruções  "}, headers=h)
    assert res.status_code == 200 and res.json()["instrucoes_uso"] == "Novas instruções"

    # Editar outro campo não mexe nas instruções
    res = client.put(f"/publicacoes/{pub}", json={"titulo": "Outro título"}, headers=h)
    assert res.json()["instrucoes_uso"] == "Novas instruções"

    # Enviar vazio apaga
    res = client.put(f"/publicacoes/{pub}", json={"instrucoes_uso": ""}, headers=h)
    assert res.json()["instrucoes_uso"] is None


def test_limite_de_tamanho(client, token_estudante, projeto_id):
    assert criar(client, token_estudante, projeto_id, instrucoes_uso="x" * LIMITE_INSTRUCOES).status_code == 201
    assert criar(client, token_estudante, projeto_id, instrucoes_uso="x" * (LIMITE_INSTRUCOES + 1)).status_code == 422


def test_busca_do_catalogo_encontra_pelas_instrucoes(client, token_estudante, token_professor, projeto_id):
    pub = criar(client, token_estudante, projeto_id, instrucoes_uso="Usar com tampinhas de garrafa").json()["id"]
    client.post(f"/publicacoes/{pub}/submeter", headers=auth(token_estudante))
    client.post(f"/publicacoes/{pub}/avaliar", json={"acao": "aprovar"}, headers=auth(token_professor))

    achadas = client.get("/publicacoes/?busca=tampinhas").json()
    assert [p["id"] for p in achadas] == [pub]
    assert client.get("/publicacoes/?busca=inexistente-xyz").json() == []


def test_migracao_cria_a_coluna_sem_perder_dados():
    from sqlalchemy import create_engine, text
    from app.db.migracoes import adicionar_colunas_publicacao

    engine = create_engine("sqlite:///:memory:")
    with engine.begin() as conn:
        conn.execute(text("CREATE TABLE publicacoes (id INTEGER PRIMARY KEY, titulo VARCHAR, conteudo TEXT)"))
        conn.execute(text("INSERT INTO publicacoes (titulo, conteudo) VALUES ('Antiga', 'texto')"))
    assert "instrucoes_uso" in adicionar_colunas_publicacao(engine)
    with engine.connect() as conn:
        assert conn.execute(text("SELECT titulo, instrucoes_uso FROM publicacoes")).fetchall() == [("Antiga", None)]
