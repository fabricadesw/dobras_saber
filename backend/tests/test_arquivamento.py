"""Arquivamento de projeto (RF-PRO-03): projeto congelado, publicações aprovadas continuam públicas."""
import pytest

from tests.conftest import auth, _login

# RN-08: todo envio de arquivo leva o aceite da declaração de autorização de divulgação
DECLARACAO = {"declaracao_autorizacao": "true"}


def criar_projeto(client, token, classificacao, nome="Projeto", **extra):
    res = client.post("/projetos/", json={"nome": nome, **classificacao, **extra}, headers=auth(token))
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


@pytest.fixture
def projeto_aprovado(client, token_professor, token_estudante, classificacao):
    """Projeto do professor com uma publicação aprovada: (projeto_id, publicacao_id)."""
    pid = criar_projeto(client, token_professor, classificacao, status="concluido")
    # Publicação criada enquanto o projeto estava em andamento
    client.put(f"/projetos/{pid}", json={"status": "em_andamento"}, headers=auth(token_professor))
    pub = criar_pub(client, token_estudante, pid)
    aprovar(client, pub, token_estudante, token_professor)
    client.put(f"/projetos/{pid}", json={"status": "concluido"}, headers=auth(token_professor))
    return pid, pub


def test_coordenador_arquiva_e_desarquiva_mantendo_o_status(client, token_professor, projeto_aprovado):
    pid, _ = projeto_aprovado
    h = auth(token_professor)
    res = client.post(f"/projetos/{pid}/arquivar", headers=h)
    assert res.status_code == 200
    assert res.json()["arquivado"] is True and res.json()["arquivado_em"] is not None
    assert res.json()["status"] == "concluido"

    assert client.post(f"/projetos/{pid}/arquivar", headers=h).status_code == 400  # já arquivado

    res = client.post(f"/projetos/{pid}/desarquivar", headers=h)
    assert res.status_code == 200
    assert res.json()["arquivado"] is False and res.json()["status"] == "concluido"  # volta como estava
    assert client.post(f"/projetos/{pid}/desarquivar", headers=h).status_code == 400


def test_bloqueia_com_publicacoes_em_andamento_e_lista_quais(client, token_professor, token_estudante, classificacao):
    pid = criar_projeto(client, token_professor, classificacao)
    criar_pub(client, token_estudante, pid, titulo="Rascunho A")
    enviada = criar_pub(client, token_estudante, pid, titulo="Enviada B")
    client.post(f"/publicacoes/{enviada}/submeter", headers=auth(token_estudante))

    res = client.post(f"/projetos/{pid}/arquivar", headers=auth(token_professor))
    assert res.status_code == 409
    detalhe = res.json()["detail"]
    assert "2 publicações" in detalhe
    assert '"Rascunho A" (rascunho)' in detalhe and '"Enviada B" (enviada para avaliação)' in detalhe


def test_quem_pode_arquivar(client, token_admin, token_professor, token_estudante, criar_usuario, classificacao):
    pid = criar_projeto(client, token_professor, classificacao)
    criar_usuario("Prof Colab", "colab@teste.com", "senha123", "professor")
    colab_token = _login(client, "colab@teste.com")
    colab_id = client.get("/usuarios/me", headers=auth(colab_token)).json()["id"]
    client.post(f"/projetos/{pid}/colaboradores", json={"usuario_id": colab_id}, headers=auth(token_professor))

    assert client.post(f"/projetos/{pid}/arquivar", headers=auth(token_estudante)).status_code == 403
    assert client.post(f"/projetos/{pid}/arquivar", headers=auth(colab_token)).status_code == 403
    assert client.post(f"/projetos/{pid}/arquivar", headers=auth(token_admin)).status_code == 200
    assert client.post(f"/projetos/{pid}/desarquivar", headers=auth(colab_token)).status_code == 403
    assert client.post(f"/projetos/{pid}/desarquivar", headers=auth(token_admin)).status_code == 200


def test_projeto_arquivado_fica_congelado(client, token_admin, token_professor, criar_usuario, projeto_aprovado):
    pid, _ = projeto_aprovado
    outro = criar_usuario("Prof Outro", "outro@teste.com", "senha123", "professor")
    client.post(f"/projetos/{pid}/arquivar", headers=auth(token_professor))

    for token in (token_professor, token_admin):
        res = client.put(f"/projetos/{pid}", json={"nome": "Novo nome"}, headers=auth(token))
        assert res.status_code == 409 and "arquivado" in res.json()["detail"]
        assert client.post(f"/projetos/{pid}/colaboradores", json={"usuario_id": outro.id},
                           headers=auth(token)).status_code == 409
    assert client.put(f"/projetos/{pid}/coordenador", json={"usuario_id": outro.id},
                      headers=auth(token_admin)).status_code == 409


def test_publicacoes_do_projeto_arquivado_ficam_congeladas_mas_publicas(
        client, token_admin, token_professor, projeto_aprovado):
    pid, pub = projeto_aprovado
    client.post(f"/projetos/{pid}/arquivar", headers=auth(token_professor))

    # Continua no catálogo público
    publico = client.get("/publicacoes/").json()
    assert [p["id"] for p in publico] == [pub]
    assert publico[0]["projeto"]["arquivado"] is True

    # Ninguém altera, nem o admin: editar, excluir e anexar arquivo
    for token in (token_professor, token_admin):
        assert client.put(f"/publicacoes/{pub}", json={"titulo": "X"}, headers=auth(token)).status_code == 403
        assert client.delete(f"/publicacoes/{pub}", headers=auth(token)).status_code == 403
        res = client.post(f"/publicacoes/{pub}/produtos/", data=DECLARACAO, files={"arquivo": ("a.pdf", b"%PDF-1", "application/pdf")},
                          headers=auth(token))
        assert res.status_code == 403

    # Desarquivou -> volta a poder corrigir
    client.post(f"/projetos/{pid}/desarquivar", headers=auth(token_professor))
    assert client.put(f"/publicacoes/{pub}", json={"titulo": "Corrigido"}, headers=auth(token_admin)).status_code == 200


def test_projeto_arquivado_nao_recebe_publicacao_e_some_da_lista(
        client, token_professor, token_estudante, projeto_aprovado):
    pid, _ = projeto_aprovado
    client.put(f"/projetos/{pid}", json={"status": "em_andamento"}, headers=auth(token_professor))
    client.post(f"/projetos/{pid}/arquivar", headers=auth(token_professor))

    res = client.post("/publicacoes/", json={"tipo_produto": "artigo", "titulo": "Nova", "conteudo": "c", "projeto_id": pid},
                      headers=auth(token_estudante))
    assert res.status_code == 400 and "arquivado" in res.json()["detail"]

    assert client.get("/projetos/").json() == []                    # escondido por padrão
    todos = client.get("/projetos/?arquivados=true").json()           # painel pede com arquivados
    assert [p["id"] for p in todos] == [pid] and todos[0]["arquivado"] is True
    assert client.get(f"/projetos/{pid}").json()["arquivado"] is True


def test_coluna_arquivado_em_criada_na_migracao():
    """A migração acrescenta a coluna em bancos que já existem (sem apagar nada)."""
    from sqlalchemy import create_engine, inspect, text
    from app.db.migracoes import adicionar_colunas_projeto

    engine = create_engine("sqlite:///:memory:")
    with engine.begin() as conn:
        conn.execute(text("CREATE TABLE categorias (id INTEGER PRIMARY KEY, nome VARCHAR)"))
        conn.execute(text("CREATE TABLE areas_conhecimento (codigo VARCHAR(8) PRIMARY KEY)"))
        conn.execute(text("CREATE TABLE projetos (id INTEGER PRIMARY KEY, titulo VARCHAR, status VARCHAR)"))
        conn.execute(text("INSERT INTO projetos (titulo, status) VALUES ('Antigo', 'concluido')"))
    criadas = adicionar_colunas_projeto(engine)
    assert "arquivado_em" in criadas
    assert "arquivado_em" in {c["name"] for c in inspect(engine).get_columns("projetos")}
    assert adicionar_colunas_projeto(engine) == []  # idempotente
    with engine.connect() as conn:
        assert conn.execute(text("SELECT titulo, arquivado_em FROM projetos")).fetchall() == [("Antigo", None)]
