"""Equipe do projeto: Coordenador + Professores colaboradores (RN-01, RN-07, RF-EST-02)."""
import pytest

from app.models.projeto import Projeto
from tests.conftest import auth, _login, projeto_padrao_id


# ---------------------------------------------------------------------------
# Auxiliares
# ---------------------------------------------------------------------------

@pytest.fixture
def prof2(client, criar_usuario):
    """Segundo professor: (id, token)."""
    u = criar_usuario("Prof Colaboradora", "prof2@teste.com", "senha123", "professor")
    return u.id, _login(client, "prof2@teste.com")


@pytest.fixture
def prof3(client, criar_usuario):
    """Terceiro professor, fora da equipe: (id, token)."""
    u = criar_usuario("Prof de Fora", "prof3@teste.com", "senha123", "professor")
    return u.id, _login(client, "prof3@teste.com")


def _id_do(client, token):
    return client.get("/usuarios/me", headers=auth(token)).json()["id"]


def criar_projeto(client, token, classificacao, nome="Projeto", **extra):
    return client.post("/projetos/", json={"nome": nome, **classificacao, **extra}, headers=auth(token))


def pub_submetida(client, token_estudante, projeto_id):
    res = client.post("/publicacoes/", json={"tipo_produto": "artigo", "titulo": "Pub", "conteudo": "c", "projeto_id": projeto_id},
                      headers=auth(token_estudante))
    assert res.status_code == 201, res.text
    pid = res.json()["id"]
    assert client.post(f"/publicacoes/{pid}/submeter", headers=auth(token_estudante)).status_code == 200
    return pid


# ---------------------------------------------------------------------------
# Criação e coordenador
# ---------------------------------------------------------------------------

def test_professor_que_cria_vira_coordenador(client, token_professor, classificacao):
    res = criar_projeto(client, token_professor, classificacao)
    assert res.status_code == 201
    dados = res.json()
    assert dados["coordenador"]["nome"] == "Prof Orientador"
    assert dados["colaboradores"] == []
    assert "email" not in dados["coordenador"]  # rota pública: sem e-mail


def test_professor_nao_escolhe_outro_coordenador(client, token_professor, prof2, classificacao):
    res = criar_projeto(client, token_professor, classificacao, coordenador_id=prof2[0])
    assert res.json()["coordenador"]["nome"] == "Prof Orientador"


def test_admin_precisa_indicar_coordenador(client, token_admin, token_professor, token_estudante, classificacao):
    res = criar_projeto(client, token_admin, classificacao)
    assert res.status_code == 400 and "coordenador" in res.json()["detail"]

    # Coordenador precisa ser professor
    aluno = _id_do(client, token_estudante)
    assert criar_projeto(client, token_admin, classificacao, coordenador_id=aluno).status_code == 400
    assert criar_projeto(client, token_admin, classificacao, coordenador_id=9999).status_code == 404

    prof = _id_do(client, token_professor)
    res = criar_projeto(client, token_admin, classificacao, coordenador_id=prof)
    assert res.status_code == 201 and res.json()["coordenador"]["id"] == prof


def test_professor_inativo_nao_entra_na_equipe(client, token_admin, criar_usuario, db_session, classificacao):
    inativo = criar_usuario("Prof Inativo", "inativo@teste.com", "senha123", "professor")
    inativo.status = "inativo"
    db_session.commit()
    res = criar_projeto(client, token_admin, classificacao, coordenador_id=inativo.id)
    assert res.status_code == 400 and "ativo" in res.json()["detail"]


# ---------------------------------------------------------------------------
# Edição do projeto (b): coordenador e admin
# ---------------------------------------------------------------------------

def test_so_coordenador_e_admin_editam_projeto(client, token_professor, token_admin, prof2, classificacao):
    pid = criar_projeto(client, token_professor, classificacao).json()["id"]
    client.post(f"/projetos/{pid}/colaboradores", json={"usuario_id": prof2[0]}, headers=auth(token_professor))

    assert client.put(f"/projetos/{pid}", json={"nome": "Novo"}, headers=auth(token_professor)).status_code == 200
    assert client.put(f"/projetos/{pid}", json={"nome": "Admin"}, headers=auth(token_admin)).status_code == 200
    # Colaborador avalia, mas não muda o projeto
    res = client.put(f"/projetos/{pid}", json={"nome": "Colab"}, headers=auth(prof2[1]))
    assert res.status_code == 403


def test_projeto_antigo_sem_coordenador_so_admin_edita(client, token_admin, token_professor, db_session, classificacao):
    antigo = Projeto(nome="Antigo", status="em_andamento", **classificacao)
    db_session.add(antigo)
    db_session.commit()
    assert client.put(f"/projetos/{antigo.id}", json={"nome": "X"}, headers=auth(token_professor)).status_code == 403
    assert client.put(f"/projetos/{antigo.id}", json={"nome": "X"}, headers=auth(token_admin)).status_code == 200


# ---------------------------------------------------------------------------
# Colaboradores (c): coordenador e admin adicionam/removem; colaborador não sai sozinho
# ---------------------------------------------------------------------------

def test_coordenador_adiciona_e_remove_colaborador(client, token_professor, prof2, classificacao):
    h = auth(token_professor)
    pid = criar_projeto(client, token_professor, classificacao).json()["id"]

    res = client.post(f"/projetos/{pid}/colaboradores", json={"usuario_id": prof2[0]}, headers=h)
    assert res.status_code == 200
    assert [c["nome"] for c in res.json()["colaboradores"]] == ["Prof Colaboradora"]

    # Repetido -> 409
    assert client.post(f"/projetos/{pid}/colaboradores", json={"usuario_id": prof2[0]}, headers=h).status_code == 409

    res = client.delete(f"/projetos/{pid}/colaboradores/{prof2[0]}", headers=h)
    assert res.status_code == 200 and res.json()["colaboradores"] == []


def test_colaborador_nao_sai_nem_gerencia_equipe(client, token_professor, prof2, prof3, classificacao):
    pid = criar_projeto(client, token_professor, classificacao).json()["id"]
    client.post(f"/projetos/{pid}/colaboradores", json={"usuario_id": prof2[0]}, headers=auth(token_professor))

    # Não sai por conta própria
    assert client.delete(f"/projetos/{pid}/colaboradores/{prof2[0]}", headers=auth(prof2[1])).status_code == 403
    # Não adiciona outros
    res = client.post(f"/projetos/{pid}/colaboradores", json={"usuario_id": prof3[0]}, headers=auth(prof2[1]))
    assert res.status_code == 403


def test_admin_gerencia_colaboradores(client, token_admin, token_professor, prof2, classificacao):
    pid = criar_projeto(client, token_professor, classificacao).json()["id"]
    h = auth(token_admin)
    assert client.post(f"/projetos/{pid}/colaboradores", json={"usuario_id": prof2[0]}, headers=h).status_code == 200
    assert client.delete(f"/projetos/{pid}/colaboradores/{prof2[0]}", headers=h).status_code == 200


def test_coordenador_nao_e_removido_como_colaborador(client, token_professor, token_admin, classificacao):
    pid = criar_projeto(client, token_professor, classificacao).json()["id"]
    prof = _id_do(client, token_professor)
    res = client.delete(f"/projetos/{pid}/colaboradores/{prof}", headers=auth(token_admin))
    assert res.status_code == 400


def test_estudante_nao_entra_na_equipe(client, token_professor, token_estudante, classificacao):
    pid = criar_projeto(client, token_professor, classificacao).json()["id"]
    aluno = _id_do(client, token_estudante)
    res = client.post(f"/projetos/{pid}/colaboradores", json={"usuario_id": aluno}, headers=auth(token_professor))
    assert res.status_code == 400


# ---------------------------------------------------------------------------
# Troca de coordenador: só admin; o anterior sai da equipe
# ---------------------------------------------------------------------------

def test_admin_troca_coordenador_e_anterior_sai(client, token_admin, token_professor, prof2, classificacao):
    pid = criar_projeto(client, token_professor, classificacao).json()["id"]
    res = client.put(f"/projetos/{pid}/coordenador", json={"usuario_id": prof2[0]}, headers=auth(token_admin))
    assert res.status_code == 200
    dados = res.json()
    assert dados["coordenador"]["id"] == prof2[0]
    assert dados["colaboradores"] == []  # o anterior saiu da equipe

    # O antigo coordenador já não edita
    assert client.put(f"/projetos/{pid}", json={"nome": "X"}, headers=auth(token_professor)).status_code == 403


def test_colaborador_promovido_a_coordenador(client, token_admin, token_professor, prof2, classificacao):
    pid = criar_projeto(client, token_professor, classificacao).json()["id"]
    client.post(f"/projetos/{pid}/colaboradores", json={"usuario_id": prof2[0]}, headers=auth(token_professor))
    dados = client.put(f"/projetos/{pid}/coordenador", json={"usuario_id": prof2[0]},
                       headers=auth(token_admin)).json()
    assert dados["coordenador"]["id"] == prof2[0] and dados["colaboradores"] == []


def test_so_admin_troca_coordenador(client, token_professor, prof2, classificacao):
    pid = criar_projeto(client, token_professor, classificacao).json()["id"]
    res = client.put(f"/projetos/{pid}/coordenador", json={"usuario_id": prof2[0]}, headers=auth(token_professor))
    assert res.status_code == 403


def test_admin_define_coordenador_de_projeto_antigo(client, token_admin, token_professor, db_session, classificacao):
    antigo = Projeto(nome="Antigo", status="em_andamento", **classificacao)
    db_session.add(antigo)
    db_session.commit()
    assert [p["nome"] for p in client.get("/projetos/?sem_coordenador=true").json()] == ["Antigo"]

    prof = _id_do(client, token_professor)
    res = client.put(f"/projetos/{antigo.id}/coordenador", json={"usuario_id": prof}, headers=auth(token_admin))
    assert res.status_code == 200
    assert client.get("/projetos/?sem_coordenador=true").json() == []


# ---------------------------------------------------------------------------
# Avaliação (a): só a equipe; fila de revisão por professor; admin só consulta
# ---------------------------------------------------------------------------

def test_so_equipe_avalia(client, token_professor, token_estudante, token_admin, prof2, prof3, classificacao):
    pid = criar_projeto(client, token_professor, classificacao).json()["id"]
    client.post(f"/projetos/{pid}/colaboradores", json={"usuario_id": prof2[0]}, headers=auth(token_professor))

    pub = pub_submetida(client, token_estudante, pid)
    # Professor de fora: 403
    res = client.post(f"/publicacoes/{pub}/avaliar", json={"acao": "aprovar"}, headers=auth(prof3[1]))
    assert res.status_code == 403 and "equipe" in res.json()["detail"]
    # Admin continua sem avaliar (RN-07)
    assert client.post(f"/publicacoes/{pub}/avaliar", json={"acao": "aprovar"},
                       headers=auth(token_admin)).status_code == 403
    # Colaboradora avalia
    res = client.post(f"/publicacoes/{pub}/avaliar", json={"acao": "devolver", "parecer": "Ajustar"},
                      headers=auth(prof2[1]))
    assert res.status_code == 200

    # Coordenador avalia
    client.post(f"/publicacoes/{pub}/submeter", headers=auth(token_estudante))
    res = client.post(f"/publicacoes/{pub}/avaliar", json={"acao": "aprovar"}, headers=auth(token_professor))
    assert res.status_code == 200


def test_fila_de_revisao_por_professor(client, token_professor, token_estudante, token_admin, prof3, classificacao):
    meu = criar_projeto(client, token_professor, classificacao, nome="Meu").json()["id"]
    outro = criar_projeto(client, prof3[1], classificacao, nome="Outro").json()["id"]
    pub_meu = pub_submetida(client, token_estudante, meu)
    pub_outro = pub_submetida(client, token_estudante, outro)
    pub_antigo = pub_submetida(client, token_estudante, projeto_padrao_id())  # sem coordenador

    fila = {p["id"] for p in client.get("/publicacoes/pendentes", headers=auth(token_professor)).json()}
    assert fila == {pub_meu, pub_antigo}

    fila_admin = {p["id"] for p in client.get("/publicacoes/pendentes", headers=auth(token_admin)).json()}
    assert fila_admin == {pub_meu, pub_outro, pub_antigo}


def test_transicao_projeto_sem_coordenador_qualquer_professor_avalia(client, token_estudante, prof3, projeto_padrao):
    pub = pub_submetida(client, token_estudante, projeto_padrao)
    res = client.post(f"/publicacoes/{pub}/avaliar", json={"acao": "aprovar"}, headers=auth(prof3[1]))
    assert res.status_code == 200


# ---------------------------------------------------------------------------
# Edição de publicações por professor: só nos projetos da sua equipe
# ---------------------------------------------------------------------------

def test_professor_so_edita_publicacoes_dos_seus_projetos(client, token_professor, token_estudante, token_admin,
                                                          prof3, classificacao):
    pid = criar_projeto(client, token_professor, classificacao).json()["id"]
    pub = pub_submetida(client, token_estudante, pid)

    assert client.put(f"/publicacoes/{pub}", json={"titulo": "Prof"}, headers=auth(token_professor)).status_code == 200
    assert client.put(f"/publicacoes/{pub}", json={"titulo": "Fora"}, headers=auth(prof3[1])).status_code == 403
    assert client.put(f"/publicacoes/{pub}", json={"titulo": "Admin"}, headers=auth(token_admin)).status_code == 200


# ---------------------------------------------------------------------------
# Listagens
# ---------------------------------------------------------------------------

def test_filtro_meus_projetos(client, token_professor, prof2, prof3, classificacao):
    a = criar_projeto(client, token_professor, classificacao, nome="A").json()["id"]
    criar_projeto(client, prof3[1], classificacao, nome="B")
    client.post(f"/projetos/{a}/colaboradores", json={"usuario_id": prof2[0]}, headers=auth(token_professor))

    assert [p["nome"] for p in client.get("/projetos/?meus=true", headers=auth(token_professor)).json()] == ["A"]
    assert [p["nome"] for p in client.get("/projetos/?meus=true", headers=auth(prof2[1])).json()] == ["A"]
    assert client.get("/projetos/?meus=true").status_code == 401


def test_lista_de_professores_para_a_equipe(client, token_professor, token_estudante, token_admin, prof2):
    res = client.get("/usuarios/professores", headers=auth(token_professor))
    assert res.status_code == 200
    assert {u["nome"] for u in res.json()} == {"Prof Orientador", "Prof Colaboradora"}
    assert [u["nome"] for u in client.get("/usuarios/professores?busca=colab", headers=auth(token_admin)).json()] \
        == ["Prof Colaboradora"]
    assert client.get("/usuarios/professores", headers=auth(token_estudante)).status_code == 403
    assert client.get("/usuarios/professores").status_code == 401


def test_publicacao_mostra_coordenador_do_projeto(client, token_professor, token_estudante, classificacao):
    pid = criar_projeto(client, token_professor, classificacao).json()["id"]
    pub = pub_submetida(client, token_estudante, pid)
    dados = client.get(f"/publicacoes/{pub}", headers=auth(token_estudante)).json()
    assert dados["projeto"]["coordenador"]["nome"] == "Prof Orientador"


def test_excluir_projeto_apaga_a_equipe(client, token_admin, token_professor, prof2, db_session, classificacao):
    from app.models.projeto_professor import ProjetoProfessor
    pid = criar_projeto(client, token_professor, classificacao).json()["id"]
    client.post(f"/projetos/{pid}/colaboradores", json={"usuario_id": prof2[0]}, headers=auth(token_professor))
    assert client.delete(f"/projetos/{pid}", headers=auth(token_admin)).status_code == 200
    db_session.expire_all()
    assert db_session.query(ProjetoProfessor).filter(ProjetoProfessor.projeto_id == pid).count() == 0
