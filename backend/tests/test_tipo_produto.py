"""Tipo de produto (RN-14, RF-VIS-02): lista fixa do FORPROEX (2007, Quadro 9) + "Material didático"."""
import pytest

from app.core.tipos_produto import CODIGOS_TIPO_PRODUTO, TIPOS_PRODUTO
from app.models.publicacao import Publicacao
from app.models.usuario import Usuario
from tests.conftest import auth


@pytest.fixture
def projeto_id(client, token_professor, classificacao):
    res = client.post("/projetos/", json={"nome": "MATEC", **classificacao}, headers=auth(token_professor))
    assert res.status_code == 201, res.text
    return res.json()["id"]


def criar(client, token, projeto_id, **campos):
    return client.post("/publicacoes/", json={"titulo": "Jogo das Frações", "conteudo": "Material",
                                             "projeto_id": projeto_id, **campos}, headers=auth(token))


def aprovar(client, pub, token_estudante, token_professor):
    client.post(f"/publicacoes/{pub}/submeter", headers=auth(token_estudante))
    assert client.post(f"/publicacoes/{pub}/avaliar", json={"acao": "aprovar"},
                       headers=auth(token_professor)).status_code == 200


def test_lista_publica_na_ordem_com_definicoes(client):
    res = client.get("/tipos-produto/")
    assert res.status_code == 200
    lista = res.json()
    assert len(lista) == 21  # 20 do FORPROEX + Material didático
    assert lista[0] == {"codigo": "livro", "nome": "Livro",
                        "definicao": "Produção efetivada (não incluir no prelo); inclui traduções de livro."}
    assert [t["codigo"] for t in lista[-2:]] == ["material_didatico", "outros"]  # "Outros" por último
    assert all(t["definicao"] for t in lista)


def test_codigos_sao_unicos():
    assert len(CODIGOS_TIPO_PRODUTO) == len(set(CODIGOS_TIPO_PRODUTO)) == len(TIPOS_PRODUTO)


def test_tipo_obrigatorio_ao_criar(client, token_estudante, projeto_id):
    assert criar(client, token_estudante, projeto_id).status_code == 422
    res = criar(client, token_estudante, projeto_id, tipo_produto="jogo_educativo")
    assert res.status_code == 201
    assert res.json()["tipo_produto"] == "jogo_educativo"
    assert res.json()["tipo_produto_nome"] == "Jogo educativo"


def test_tipo_invalido_e_recusado(client, token_estudante, projeto_id):
    res = criar(client, token_estudante, projeto_id, tipo_produto="podcast")
    assert res.status_code == 422
    # Maiúsculas e espaços são normalizados
    assert criar(client, token_estudante, projeto_id, tipo_produto=" MANUAL ").json()["tipo_produto"] == "manual"


def test_trocar_o_tipo_ao_editar_e_nao_apagar(client, token_estudante, projeto_id):
    pub = criar(client, token_estudante, projeto_id, tipo_produto="artigo").json()["id"]
    h = auth(token_estudante)
    res = client.put(f"/publicacoes/{pub}", json={"tipo_produto": "material_didatico"}, headers=h)
    assert res.status_code == 200 and res.json()["tipo_produto_nome"] == "Material didático"
    # null não apaga o tipo
    res = client.put(f"/publicacoes/{pub}", json={"tipo_produto": None, "titulo": "Novo"}, headers=h)
    assert res.status_code == 200 and res.json()["tipo_produto"] == "material_didatico"
    assert client.put(f"/publicacoes/{pub}", json={"tipo_produto": "xyz"}, headers=h).status_code == 422


def test_publicacao_antiga_fica_pendente_e_escolhe_ao_editar(client, token_estudante, projeto_id, db_session):
    autor = db_session.query(Usuario).filter(Usuario.email == "estudante@teste.com").first()
    antiga = Publicacao(titulo="Antiga", conteudo="c", autor_id=autor.id, status="rascunho", projeto_id=projeto_id)
    db_session.add(antiga)
    db_session.commit()
    h = auth(token_estudante)

    dados = client.get(f"/publicacoes/{antiga.id}", headers=h).json()
    assert dados["tipo_produto"] is None and dados["tipo_produto_nome"] is None  # pendente

    res = client.put(f"/publicacoes/{antiga.id}", json={"titulo": "Corrigido"}, headers=h)
    assert res.status_code == 400 and res.json()["detail"] == "Escolha o tipo de produto da publicação."
    res = client.put(f"/publicacoes/{antiga.id}", json={"titulo": "Corrigido", "tipo_produto": "relatorio_tecnico"},
                     headers=h)
    assert res.status_code == 200 and res.json()["tipo_produto"] == "relatorio_tecnico"


def test_filtro_por_tipo_no_catalogo_e_nas_listas(client, token_estudante, token_professor, token_admin, projeto_id):
    jogo = criar(client, token_estudante, projeto_id, tipo_produto="jogo_educativo").json()["id"]
    manual = criar(client, token_estudante, projeto_id, tipo_produto="manual").json()["id"]
    for pub in (jogo, manual):
        aprovar(client, pub, token_estudante, token_professor)

    assert [p["id"] for p in client.get("/publicacoes/?tipo_produto=jogo_educativo").json()] == [jogo]
    assert [p["id"] for p in client.get("/publicacoes/?tipo_produto=manual").json()] == [manual]
    assert len(client.get("/publicacoes/").json()) == 2
    assert [p["id"] for p in client.get("/publicacoes/minhas?tipo_produto=manual",
                                        headers=auth(token_estudante)).json()] == [manual]
    assert [p["id"] for p in client.get("/publicacoes/gestao?tipo_produto=jogo_educativo",
                                        headers=auth(token_admin)).json()] == [jogo]


def test_catalogo_traz_o_nome_do_tipo(client, token_estudante, token_professor, projeto_id):
    pub = criar(client, token_estudante, projeto_id, tipo_produto="aplicativo").json()["id"]
    aprovar(client, pub, token_estudante, token_professor)
    item = client.get("/publicacoes/").json()[0]
    assert item["tipo_produto_nome"] == "Aplicativo para computador"


def test_migracao_cria_a_coluna_sem_perder_dados():
    from sqlalchemy import create_engine, text
    from app.db.migracoes import adicionar_colunas_publicacao

    engine = create_engine("sqlite:///:memory:")
    with engine.begin() as conn:
        conn.execute(text("CREATE TABLE publicacoes (id INTEGER PRIMARY KEY, titulo VARCHAR, conteudo TEXT)"))
        conn.execute(text("INSERT INTO publicacoes (titulo, conteudo) VALUES ('Antiga', 'texto')"))
    assert "tipo_produto" in adicionar_colunas_publicacao(engine)
    with engine.connect() as conn:
        assert conn.execute(text("SELECT titulo, tipo_produto FROM publicacoes")).fetchall() == [("Antiga", None)]
