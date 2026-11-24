"""Classificação de projetos: tipo (categoria) + Áreas do Conhecimento do CNPq."""
import pytest
from sqlalchemy import create_engine, inspect, text

from app.db.migracoes import adicionar_colunas_projeto, carregar_areas_cnpq
from app.models.projeto import Projeto
from tests.conftest import auth, professor_teste_id

# Códigos reais da tabela do CNPq
EXATAS = "10000003"                 # grande área
COMPUTACAO = "10300007"             # área (tem subáreas)
METODOLOGIA = "10303006"            # subárea (tem especialidades)
ENG_SOFTWARE = "10303022"           # especialidade (último nível)
SAUDE = "40000001"                  # grande área
EDUCACAO_FISICA = "40900002"        # área SEM subáreas -> termina no nível 2
PROB_EST_APLICADAS = "10203001"     # subárea SEM especialidades -> termina no nível 3


def criar_projeto(client, token, nome, categoria_id, area_codigo, **extra):
    # Quando quem cria é o admin, o coordenador é obrigatório; para o professor é ignorado
    extra.setdefault("coordenador_id", professor_teste_id())
    return client.post("/projetos/", json={
        "nome": nome, "categoria_id": categoria_id, "area_codigo": area_codigo, **extra
    }, headers=auth(token))


# ---------------------------------------------------------------------------
# Tabela do CNPq
# ---------------------------------------------------------------------------

def test_tabela_cnpq_completa():
    areas = carregar_areas_cnpq()
    por_nivel = {n: sum(1 for a in areas if a["nivel"] == n) for n in (1, 2, 3, 4)}
    assert por_nivel == {1: 9, 2: 88, 3: 366, 4: 872}
    assert len({a["codigo"] for a in areas}) == 1335


def test_api_navega_pelos_niveis(client):
    grandes = client.get("/areas/").json()
    assert len(grandes) == 9
    assert all(a["nivel"] == 1 and not a["folha"] for a in grandes)

    areas_exatas = client.get(f"/areas/?pai={EXATAS}").json()
    assert "Ciência da Computação" in [a["nome"] for a in areas_exatas]

    especialidades = client.get(f"/areas/?pai={METODOLOGIA}").json()
    assert "Engenharia de Software" in [a["nome"] for a in especialidades]
    assert all(a["folha"] for a in especialidades)

    # Área sem subdivisões: nenhum filho
    assert client.get(f"/areas/?pai={EDUCACAO_FISICA}").json() == []


def test_detalhe_traz_caminho_e_busca_por_nome(client):
    det = client.get(f"/areas/{ENG_SOFTWARE}").json()
    assert [c["nome"] for c in det["caminho"]] == [
        "Ciências Exatas e da Terra", "Ciência da Computação",
        "Metodologia e Técnicas da Computação", "Engenharia de Software",
    ]
    assert [c["nome_nivel"] for c in det["caminho"]] == ["grande área", "área", "subárea", "especialidade"]
    assert client.get("/areas/99999999").status_code == 404

    achados = client.get("/areas/busca?q=engenharia de soft").json()
    assert achados[0]["codigo"] == ENG_SOFTWARE
    assert client.get("/areas/busca?q=en").status_code == 422  # mínimo 3 letras


# ---------------------------------------------------------------------------
# Regras de classificação do projeto
# ---------------------------------------------------------------------------

def test_projeto_exige_tipo_e_area(client, token_professor, classificacao):
    h = auth(token_professor)
    assert client.post("/projetos/", json={"nome": "Sem nada"}, headers=h).status_code == 422
    assert client.post("/projetos/", json={"nome": "Sem área", "categoria_id": classificacao["categoria_id"]},
                       headers=h).status_code == 422


@pytest.mark.parametrize("codigo,mensagem", [
    (EXATAS, "escolha a área"),
    (COMPUTACAO, "escolha a subárea"),
    (METODOLOGIA, "escolha a especialidade"),
])
def test_classificacao_incompleta_e_recusada(client, token_professor, classificacao, codigo, mensagem):
    res = criar_projeto(client, token_professor, "P", classificacao["categoria_id"], codigo)
    assert res.status_code == 400
    assert mensagem in res.json()["detail"]


@pytest.mark.parametrize("codigo,niveis", [
    (ENG_SOFTWARE, 4),          # caminho completo
    (PROB_EST_APLICADAS, 3),    # subárea sem especialidade
    (EDUCACAO_FISICA, 2),       # área sem subárea
])
def test_classificacao_termina_no_ultimo_nivel_disponivel(client, token_professor, classificacao, codigo, niveis):
    res = criar_projeto(client, token_professor, "P", classificacao["categoria_id"], codigo)
    assert res.status_code == 201, res.text
    corpo = res.json()
    assert corpo["classificacao_completa"] is True
    assert corpo["area_codigo"] == codigo
    assert len(corpo["area_caminho"]) == niveis
    assert corpo["categoria"]["nome"] == "Pesquisa"


def test_tipo_ou_area_inexistentes(client, token_professor, classificacao):
    assert criar_projeto(client, token_professor, "P", 9999, ENG_SOFTWARE).status_code == 400
    assert criar_projeto(client, token_professor, "P", classificacao["categoria_id"], "99999999").status_code == 400


# ---------------------------------------------------------------------------
# Filtros
# ---------------------------------------------------------------------------

def test_filtros_por_area_em_qualquer_nivel_e_por_tipo(client, token_admin, db_session, classificacao):
    from app.models.categoria import Categoria
    extensao = db_session.query(Categoria).filter(Categoria.nome == "Extensão").one()  # tipo fixo (R13)

    cat = classificacao["categoria_id"]
    criar_projeto(client, token_admin, "Software Livre", cat, ENG_SOFTWARE)
    criar_projeto(client, token_admin, "Estatística no Campo", cat, PROB_EST_APLICADAS)
    criar_projeto(client, token_admin, "Esporte na Escola", extensao.id, EDUCACAO_FISICA)

    def nomes(params):
        return sorted(p["nome"] for p in client.get(f"/projetos/?{params}").json())

    assert nomes(f"area={EXATAS}") == ["Estatística no Campo", "Software Livre"]
    assert nomes(f"area={COMPUTACAO}") == ["Software Livre"]
    assert nomes(f"area={METODOLOGIA}") == ["Software Livre"]
    assert nomes(f"area={SAUDE}") == ["Esporte na Escola"]
    assert nomes(f"area={EDUCACAO_FISICA}") == ["Esporte na Escola"]
    assert nomes(f"categoria_id={extensao.id}") == ["Esporte na Escola"]
    assert nomes(f"categoria_id={cat}&area={EXATAS}&busca=livre") == ["Software Livre"]
    assert nomes("area=99999999") == []


# ---------------------------------------------------------------------------
# Projetos antigos (sem classificação)
# ---------------------------------------------------------------------------

def test_projeto_antigo_fica_pendente_ate_ser_classificado(client, token_admin, db_session, classificacao):
    antigo = Projeto(nome="Projeto de 2025")  # como os que já estão no banco
    db_session.add(antigo)
    db_session.commit()
    h = auth(token_admin)

    lista = client.get("/projetos/").json()
    assert lista[0]["classificacao_completa"] is False
    assert lista[0]["area_caminho"] == []
    assert [p["nome"] for p in client.get("/projetos/?pendentes=true").json()] == ["Projeto de 2025"]

    # Editar só a situação não basta: precisa classificar
    res = client.put(f"/projetos/{antigo.id}", json={"status": "concluido"}, headers=h)
    assert res.status_code == 400
    assert "Classificação pendente" in res.json()["detail"]

    res = client.put(f"/projetos/{antigo.id}", json={"status": "concluido", **classificacao}, headers=h)
    assert res.status_code == 200 and res.json()["classificacao_completa"] is True
    assert client.get("/projetos/?pendentes=true").json() == []


def test_publicacao_com_projeto_classificado_aparece_no_catalogo(client, token_admin, token_estudante,
                                                                token_professor, classificacao):
    """A publicação traz o projeto com o caminho da área (e a listagem não quebra)."""
    pid = criar_projeto(client, token_admin, "MATEC", classificacao["categoria_id"], ENG_SOFTWARE).json()["id"]
    h = auth(token_estudante)
    pub = client.post("/publicacoes/", json={"tipo_produto": "artigo", "titulo": "T", "conteudo": "c", "projeto_id": pid}, headers=h).json()["id"]
    client.post(f"/publicacoes/{pub}/submeter", headers=h)
    client.post(f"/publicacoes/{pub}/avaliar", json={"acao": "aprovar"}, headers=auth(token_professor))

    res = client.get("/publicacoes/")
    assert res.status_code == 200
    assert res.json()[0]["projeto"]["area_caminho"][-1]["nome"] == "Engenharia de Software"


# ---------------------------------------------------------------------------
# Migração de um banco no formato antigo
# ---------------------------------------------------------------------------

def test_migracao_adiciona_colunas_sem_apagar_dados(tmp_path):
    banco = create_engine(f"sqlite:///{tmp_path / 'antigo.db'}")
    with banco.begin() as conn:
        conn.execute(text("CREATE TABLE categorias (id INTEGER PRIMARY KEY, nome VARCHAR)"))
        conn.execute(text("CREATE TABLE areas_conhecimento (codigo VARCHAR(8) PRIMARY KEY)"))
        conn.execute(text("CREATE TABLE projetos (id INTEGER PRIMARY KEY, titulo VARCHAR, descricao TEXT, status VARCHAR)"))
        conn.execute(text("INSERT INTO projetos (titulo, status) VALUES ('Projeto antigo', 'em_andamento')"))

    assert adicionar_colunas_projeto(banco) == ["categoria_id", "area_codigo", "arquivado_em"]
    assert adicionar_colunas_projeto(banco) == []  # segunda vez: nada a fazer

    colunas = {c["name"] for c in inspect(banco).get_columns("projetos")}
    assert {"categoria_id", "area_codigo", "titulo"} <= colunas
    with banco.connect() as conn:
        assert conn.execute(text("SELECT titulo, categoria_id FROM projetos")).fetchall() == [("Projeto antigo", None)]


# ---------------------------------------------------------------------------
# Entrega 2: publicação vinculada a projeto classificado, herdando o tipo
# ---------------------------------------------------------------------------

def _pub(client, token, **campos):
    return client.post("/publicacoes/", json={"tipo_produto": "artigo", "titulo": "T", "conteudo": "c", **campos}, headers=auth(token))


def test_publicacao_exige_projeto(client, token_estudante):
    assert _pub(client, token_estudante).status_code == 422
    assert _pub(client, token_estudante, projeto_id=999).status_code == 404


def test_publicacao_herda_o_tipo_do_projeto(client, token_admin, token_estudante, db_session, classificacao):
    from app.models.categoria import Categoria
    outra = db_session.query(Categoria).filter(Categoria.nome == "Ensino").one()  # tipo fixo (R13)

    pid = criar_projeto(client, token_admin, "P", classificacao["categoria_id"], ENG_SOFTWARE).json()["id"]
    # Mesmo enviando outra categoria, vale a do projeto
    res = _pub(client, token_estudante, projeto_id=pid, categoria_id=outra.id)
    assert res.status_code == 201
    assert res.json()["categoria"]["nome"] == "Pesquisa"
    pub = res.json()["id"]

    # Mudou o tipo do projeto -> as publicações acompanham
    client.put(f"/projetos/{pid}", json={"categoria_id": outra.id}, headers=auth(token_admin))
    assert client.get(f"/publicacoes/{pub}", headers=auth(token_estudante)).json()["categoria"]["nome"] == "Ensino"


def test_so_projeto_classificado_e_em_andamento_recebe_publicacao(client, token_admin, token_estudante,
                                                                 db_session, classificacao):
    pendente = Projeto(nome="Sem classificação", status="em_andamento")
    db_session.add(pendente)
    db_session.commit()
    res = _pub(client, token_estudante, projeto_id=pendente.id)
    assert res.status_code == 400 and "não foi classificado" in res.json()["detail"]

    pid = criar_projeto(client, token_admin, "Encerrado", classificacao["categoria_id"], ENG_SOFTWARE,
                        status="concluido").json()["id"]
    res = _pub(client, token_estudante, projeto_id=pid)
    assert res.status_code == 400 and "em andamento" in res.json()["detail"]


def test_publicacao_antiga_mantem_projeto_concluido_mas_sem_projeto_precisa_escolher(
        client, token_admin, token_estudante, db_session, classificacao):
    from app.models.publicacao import Publicacao
    from app.models.usuario import Usuario
    h = auth(token_estudante)
    pid = criar_projeto(client, token_admin, "P", classificacao["categoria_id"], ENG_SOFTWARE).json()["id"]
    pub = _pub(client, token_estudante, projeto_id=pid).json()["id"]

    # O projeto foi concluído depois: a publicação continua podendo ser editada
    client.put(f"/projetos/{pid}", json={"status": "concluido"}, headers=auth(token_admin))
    assert client.put(f"/publicacoes/{pub}", json={"titulo": "Novo"}, headers=h).status_code == 200

    # Publicação antiga, criada antes da regra, sem projeto
    autor = db_session.query(Usuario).filter(Usuario.email == "estudante@teste.com").first()
    antiga = Publicacao(titulo="Antiga", conteudo="c", autor_id=autor.id, status="rascunho")
    db_session.add(antiga)
    db_session.commit()
    res = client.put(f"/publicacoes/{antiga.id}", json={"titulo": "X"}, headers=h)
    assert res.status_code == 400 and "Escolha o projeto" in res.json()["detail"]
    novo = criar_projeto(client, token_admin, "Ativo", classificacao["categoria_id"], EDUCACAO_FISICA).json()["id"]
    # Publicação antiga também precisa escolher o tipo de produto (RN-14)
    res = client.put(f"/publicacoes/{antiga.id}", json={"projeto_id": novo}, headers=h)
    assert res.status_code == 400 and "tipo de produto" in res.json()["detail"]
    assert client.put(f"/publicacoes/{antiga.id}", json={"projeto_id": novo, "tipo_produto": "manual"},
                      headers=h).status_code == 200


def test_catalogo_filtra_publicacoes_por_area(client, token_admin, token_estudante, token_professor, classificacao):
    cat = classificacao["categoria_id"]
    computacao = criar_projeto(client, token_admin, "Software", cat, ENG_SOFTWARE).json()["id"]
    esporte = criar_projeto(client, token_admin, "Esporte", cat, EDUCACAO_FISICA).json()["id"]
    h = auth(token_estudante)
    for titulo, pid in [("Sobre software", computacao), ("Sobre esporte", esporte)]:
        pub = _pub(client, token_estudante, titulo=titulo, projeto_id=pid).json()["id"]
        client.post(f"/publicacoes/{pub}/submeter", headers=h)
        client.post(f"/publicacoes/{pub}/avaliar", json={"acao": "aprovar"}, headers=auth(token_professor))

    def titulos(area):
        return [p["titulo"] for p in client.get(f"/publicacoes/?area={area}").json()]

    assert titulos(EXATAS) == ["Sobre software"]
    assert titulos(METODOLOGIA) == ["Sobre software"]
    assert titulos(SAUDE) == ["Sobre esporte"]
    assert sorted(p["titulo"] for p in client.get("/publicacoes/").json()) == ["Sobre esporte", "Sobre software"]
    assert titulos("99999999") == []
    # Também na lista de gestão
    gestao = client.get(f"/publicacoes/gestao?area={SAUDE}", headers=auth(token_admin)).json()
    assert [p["titulo"] for p in gestao] == ["Sobre esporte"]
