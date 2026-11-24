"""Testes das regras de acesso por perfil (administrador, professor, estudante)."""
import pytest

from app.core.perfis import Perfil, normalizar_perfil
from tests.conftest import auth, professor_teste_id, projeto_padrao_id

# RN-08: todo envio de arquivo leva o aceite da declaração de autorização de divulgação
DECLARACAO = {"declaracao_autorizacao": "true"}


# ---------------------------------------------------------------------------
# Auxiliares
# ---------------------------------------------------------------------------

def criar_pub(client, token, titulo="Pub", **extra):
    extra.setdefault("projeto_id", projeto_padrao_id())  # projeto é obrigatório (RN-01)
    res = client.post("/publicacoes/", json={"tipo_produto": "artigo", "titulo": titulo, "conteudo": "c", **extra}, headers=auth(token))
    assert res.status_code == 201, res.text
    return res.json()["id"]


def aprovar(client, pub_id, token_autor, token_professor):
    assert client.post(f"/publicacoes/{pub_id}/submeter", headers=auth(token_autor)).status_code == 200
    res = client.post(f"/publicacoes/{pub_id}/avaliar", json={"acao": "aprovar"}, headers=auth(token_professor))
    assert res.status_code == 200, res.text


# ---------------------------------------------------------------------------
# Enum de perfis
# ---------------------------------------------------------------------------

@pytest.mark.parametrize("legado,esperado", [
    ("admin", Perfil.ADMINISTRADOR),
    ("Administrador", Perfil.ADMINISTRADOR),
    ("professor coordenador", Perfil.PROFESSOR),
    ("bolsista", Perfil.ESTUDANTE),
    ("aluno", Perfil.ESTUDANTE),
    ("estudante", Perfil.ESTUDANTE),
])
def test_normaliza_perfis_legados(legado, esperado):
    assert normalizar_perfil(legado) == esperado


def test_perfil_invalido_gera_erro():
    with pytest.raises(ValueError):
        normalizar_perfil("superusuario")


def test_usuario_legado_e_salvo_e_exibido_padronizado(client, token_bolsista):
    me = client.get("/usuarios/me", headers=auth(token_bolsista)).json()
    assert me["perfil"] == "estudante"


# ---------------------------------------------------------------------------
# /usuarios
# ---------------------------------------------------------------------------

def test_visitante_nao_lista_usuarios(client):
    assert client.get("/usuarios/").status_code == 401


def test_estudante_e_professor_nao_listam_usuarios(client, token_estudante, token_professor):
    assert client.get("/usuarios/", headers=auth(token_estudante)).status_code == 403
    assert client.get("/usuarios/", headers=auth(token_professor)).status_code == 403


def test_admin_lista_e_filtra_usuarios(client, token_admin, token_estudante, token_professor):
    todos = client.get("/usuarios/", headers=auth(token_admin))
    assert todos.status_code == 200
    assert len(todos.json()) == 3
    profs = client.get("/usuarios/?perfil=professor", headers=auth(token_admin)).json()
    assert [u["email"] for u in profs] == ["professor@teste.com"]


def test_cadastro_publico_nao_permite_administrador(client):
    res = client.post("/usuarios/", json={
        "nome": "Espertinho", "email": "hacker@teste.com", "senha": "123456", "perfil": "administrador"
    })
    assert res.status_code == 403


def test_cadastro_publico_sem_perfil_cria_estudante_ativo(client):
    res = client.post("/usuarios/", json={"nome": "Aluna", "email": "aluna@teste.com", "senha": "123456"})
    assert res.status_code == 201
    assert res.json()["perfil"] == "estudante"
    assert res.json()["status"] == "ativo"
    login = client.post("/auth/login", data={"username": "aluna@teste.com", "password": "123456"})
    assert login.status_code == 200


def test_admin_cria_professor(client, token_admin):
    res = client.post("/usuarios/", json={
        "nome": "Nova Prof", "email": "nova@teste.com", "senha": "123456", "perfil": "professor"
    }, headers=auth(token_admin))
    assert res.status_code == 201
    assert res.json()["perfil"] == "professor"


def test_perfil_invalido_e_rejeitado(client, token_admin):
    res = client.post("/usuarios/", json={
        "nome": "X", "email": "x@teste.com", "senha": "123456", "perfil": "rei"
    }, headers=auth(token_admin))
    assert res.status_code == 422


def test_estudante_nao_altera_outro_usuario(client, token_estudante, criar_usuario):
    alvo = criar_usuario("Alvo", "alvo@teste.com", "senha123", "estudante")
    res = client.put(f"/usuarios/{alvo.id}", json={"perfil": "administrador"}, headers=auth(token_estudante))
    assert res.status_code == 403


def test_admin_altera_perfil_desativa_e_reativa(client, token_admin, criar_usuario):
    alvo = criar_usuario("Alvo", "alvo@teste.com", "senha123", "estudante")
    h = auth(token_admin)

    res = client.put(f"/usuarios/{alvo.id}", json={"perfil": "professor"}, headers=h)
    assert res.status_code == 200 and res.json()["perfil"] == "professor"

    assert client.delete(f"/usuarios/{alvo.id}", headers=h).status_code == 200
    login = client.post("/auth/login", data={"username": "alvo@teste.com", "password": "senha123"})
    assert login.status_code == 400  # inativo não entra

    res = client.post(f"/usuarios/{alvo.id}/reativar", headers=h)
    assert res.status_code == 200 and res.json()["status"] == "ativo"
    login = client.post("/auth/login", data={"username": "alvo@teste.com", "password": "senha123"})
    assert login.status_code == 200


def test_admin_nao_se_desativa_nem_se_rebaixa(client, token_admin):
    h = auth(token_admin)
    me = client.get("/usuarios/me", headers=h).json()
    assert client.delete(f"/usuarios/{me['id']}", headers=h).status_code == 400
    assert client.put(f"/usuarios/{me['id']}", json={"perfil": "estudante"}, headers=h).status_code == 400


def test_usuario_altera_proprio_nome_mas_nao_perfil(client, token_estudante):
    h = auth(token_estudante)
    res = client.put("/usuarios/me", json={"nome": "Novo Nome", "perfil": "administrador"}, headers=h)
    assert res.status_code == 200
    assert res.json()["nome"] == "Novo Nome"
    assert res.json()["perfil"] == "estudante"


# ---------------------------------------------------------------------------
# Categorias e projetos
# ---------------------------------------------------------------------------

def test_categorias_sao_fixas_e_publicas(client):
    """R13: os quatro tipos de projeto, na ordem oficial, para qualquer visitante."""
    nomes = [c["nome"] for c in client.get("/categorias/").json()]
    assert nomes == ["Ensino", "Pesquisa", "Extensão", "Indissociável"]


def test_permissoes_de_projeto(client, token_admin, token_professor, token_estudante, classificacao):
    # estudante não cria
    assert client.post("/projetos/", json={"nome": "P", **classificacao}, headers=auth(token_estudante)).status_code == 403
    # professor cria e edita
    res = client.post("/projetos/", json={"nome": "Dobraduras", **classificacao}, headers=auth(token_professor))
    assert res.status_code == 201 and res.json()["nome"] == "Dobraduras"
    pid = res.json()["id"]
    assert client.put(f"/projetos/{pid}", json={"nome": "Dobraduras 2"}, headers=auth(token_professor)).status_code == 200
    # professor não exclui; admin exclui
    assert client.delete(f"/projetos/{pid}", headers=auth(token_professor)).status_code == 403
    assert client.delete(f"/projetos/{pid}", headers=auth(token_admin)).status_code == 200


def test_projeto_com_publicacao_nao_pode_ser_excluido(client, token_admin, token_estudante, classificacao):
    pid = client.post("/projetos/", json={"nome": "P", **classificacao, "coordenador_id": professor_teste_id()},
                      headers=auth(token_admin)).json()["id"]
    criar_pub(client, token_estudante, projeto_id=pid)
    assert client.delete(f"/projetos/{pid}", headers=auth(token_admin)).status_code == 409


def test_listagem_publica_com_projeto_vinculado_nao_quebra(client, token_admin, token_estudante, token_professor, classificacao):
    """Regressão do bug original: publicação com projeto derrubava a listagem inteira."""
    pid = client.post("/projetos/", json={"nome": "MATEC", **classificacao, "coordenador_id": professor_teste_id()},
                      headers=auth(token_admin)).json()["id"]
    pub = criar_pub(client, token_estudante, projeto_id=pid)
    aprovar(client, pub, token_estudante, token_professor)
    res = client.get("/publicacoes/")
    assert res.status_code == 200
    assert res.json()[0]["projeto"]["nome"] == "MATEC"


# ---------------------------------------------------------------------------
# Listagens de publicações
# ---------------------------------------------------------------------------

def test_listagem_publica_so_mostra_aprovadas(client, token_estudante, token_professor):
    rascunho = criar_pub(client, token_estudante, "Rascunho")
    submetida = criar_pub(client, token_estudante, "Submetida")
    client.post(f"/publicacoes/{submetida}/submeter", headers=auth(token_estudante))
    aprovada = criar_pub(client, token_estudante, "Aprovada")
    aprovar(client, aprovada, token_estudante, token_professor)

    ids = [p["id"] for p in client.get("/publicacoes/").json()]
    assert ids == [aprovada]
    # Mesmo pedindo outro status, a rota pública ignora e só devolve aprovadas
    ids = [p["id"] for p in client.get("/publicacoes/?status=rascunho").json()]
    assert ids == [aprovada]
    # Mesmo logado, a rota pública continua só com aprovadas
    ids = [p["id"] for p in client.get("/publicacoes/", headers=auth(token_professor)).json()]
    assert ids == [aprovada]
    assert rascunho not in ids


def test_minhas_publicacoes(client, token_estudante, token_estudante2):
    minha = criar_pub(client, token_estudante, "Minha")
    criar_pub(client, token_estudante2, "Do outro")

    assert client.get("/publicacoes/minhas").status_code == 401
    res = client.get("/publicacoes/minhas", headers=auth(token_estudante))
    assert res.status_code == 200
    assert [p["id"] for p in res.json()] == [minha]
    filtrado = client.get("/publicacoes/minhas?status=aprovado", headers=auth(token_estudante)).json()
    assert filtrado == []


def test_gestao_lista_tudo_para_admin_e_professor(client, token_admin, token_professor, token_estudante):
    criar_pub(client, token_estudante, "A")
    criar_pub(client, token_estudante, "B")
    assert client.get("/publicacoes/gestao", headers=auth(token_estudante)).status_code == 403
    assert len(client.get("/publicacoes/gestao", headers=auth(token_admin)).json()) == 2
    assert len(client.get("/publicacoes/gestao?status=rascunho", headers=auth(token_professor)).json()) == 2


def test_detalhe_de_rascunho_e_protegido(client, token_estudante, token_estudante2, token_professor):
    pub = criar_pub(client, token_estudante)
    assert client.get(f"/publicacoes/{pub}").status_code == 404                              # visitante
    assert client.get(f"/publicacoes/{pub}", headers=auth(token_estudante2)).status_code == 404  # outro aluno
    assert client.get(f"/publicacoes/{pub}", headers=auth(token_estudante)).status_code == 200   # autor
    assert client.get(f"/publicacoes/{pub}", headers=auth(token_professor)).status_code == 200   # professor


# ---------------------------------------------------------------------------
# Fluxo e edição de publicações
# ---------------------------------------------------------------------------

def test_admin_nao_avalia_publicacao(client, token_admin, token_estudante):
    pub = criar_pub(client, token_estudante)
    client.post(f"/publicacoes/{pub}/submeter", headers=auth(token_estudante))
    res = client.post(f"/publicacoes/{pub}/avaliar", json={"acao": "aprovar"}, headers=auth(token_admin))
    assert res.status_code == 403


def test_devolver_exige_parecer(client, token_professor, token_estudante):
    pub = criar_pub(client, token_estudante)
    client.post(f"/publicacoes/{pub}/submeter", headers=auth(token_estudante))
    res = client.post(f"/publicacoes/{pub}/avaliar", json={"acao": "devolver", "parecer": "  "}, headers=auth(token_professor))
    assert res.status_code == 400
    res = client.post(f"/publicacoes/{pub}/avaliar", json={"acao": "devolver", "parecer": "Ajustar"}, headers=auth(token_professor))
    assert res.status_code == 200 and res.json()["status"] == "em_correcao"


def test_autor_edita_em_correcao_mas_nao_aprovada(client, token_professor, token_estudante):
    h = auth(token_estudante)
    pub = criar_pub(client, token_estudante)
    client.post(f"/publicacoes/{pub}/submeter", headers=h)
    # submetida: autor não edita
    assert client.put(f"/publicacoes/{pub}", json={"titulo": "X"}, headers=h).status_code == 403
    client.post(f"/publicacoes/{pub}/avaliar", json={"acao": "devolver", "parecer": "Ajuste"}, headers=auth(token_professor))
    # em_correcao: autor edita e reenvia
    assert client.put(f"/publicacoes/{pub}", json={"titulo": "Corrigida"}, headers=h).status_code == 200
    aprovar(client, pub, token_estudante, token_professor)
    # aprovada: autor não edita nem exclui
    assert client.put(f"/publicacoes/{pub}", json={"titulo": "Y"}, headers=h).status_code == 403
    assert client.delete(f"/publicacoes/{pub}", headers=h).status_code == 403


def test_outro_estudante_nao_edita_nem_exclui(client, token_estudante, token_estudante2):
    pub = criar_pub(client, token_estudante)
    h2 = auth(token_estudante2)
    assert client.put(f"/publicacoes/{pub}", json={"titulo": "X"}, headers=h2).status_code == 404
    assert client.delete(f"/publicacoes/{pub}", headers=h2).status_code == 404


@pytest.mark.parametrize("gestor", ["token_professor", "token_admin"])
def test_professor_e_admin_editam_e_excluem_aprovada(request, client, gestor, token_estudante, token_professor):
    token = request.getfixturevalue(gestor)
    pub = criar_pub(client, token_estudante)
    aprovar(client, pub, token_estudante, token_professor)
    res = client.put(f"/publicacoes/{pub}", json={"titulo": "Editada pelo gestor"}, headers=auth(token))
    assert res.status_code == 200 and res.json()["titulo"] == "Editada pelo gestor"
    assert client.delete(f"/publicacoes/{pub}", headers=auth(token)).status_code == 200
    assert client.get(f"/publicacoes/{pub}", headers=auth(token)).status_code == 404


def test_dashboard_restrito(client, token_estudante, token_professor, token_admin):
    assert client.get("/dashboard/estatisticas", headers=auth(token_estudante)).status_code == 403
    assert client.get("/dashboard/estatisticas", headers=auth(token_professor)).status_code == 200
    assert client.get("/dashboard/estatisticas", headers=auth(token_admin)).status_code == 200


# ---------------------------------------------------------------------------
# Anexos (produtos)
# ---------------------------------------------------------------------------

def test_anexos_seguem_regra_de_edicao(client, token_estudante, token_estudante2, token_professor):
    pub = criar_pub(client, token_estudante)
    arquivo = {"arquivo": ("teste.pdf", b"%PDF-1.4 conteudo", "application/pdf")}

    assert client.post(f"/publicacoes/{pub}/produtos/", data=DECLARACAO, files=arquivo, headers=auth(token_estudante2)).status_code == 404
    res = client.post(f"/publicacoes/{pub}/produtos/", data=DECLARACAO, files=arquivo, headers=auth(token_estudante))
    assert res.status_code == 201
    produto_id = res.json()["id"]

    aprovar(client, pub, token_estudante, token_professor)
    # depois de aprovada, o autor não mexe mais nos anexos; o professor sim
    assert client.delete(f"/produtos/{produto_id}", headers=auth(token_estudante)).status_code == 403
    assert client.delete(f"/produtos/{produto_id}", headers=auth(token_professor)).status_code == 204


def test_perfil_desconhecido_no_banco_nao_derruba_listagem(client, token_admin, criar_usuario, db_session):
    from app.models.usuario import Usuario
    from sqlalchemy import text
    u = criar_usuario("Estranho", "estranho@teste.com", "senha123", "estudante")
    db_session.execute(text("update usuarios set perfil='zumbi' where id=:i"), {"i": u.id})
    db_session.commit()
    res = client.get("/usuarios/", headers=auth(token_admin))
    assert res.status_code == 200
    estranho = [x for x in res.json() if x["email"] == "estranho@teste.com"][0]
    assert estranho["perfil"] == "estudante"
    # e esse usuário não ganha nenhum privilégio
    token = client.post("/auth/login", data={"username": "estranho@teste.com", "password": "senha123"}).json()["access_token"]
    assert client.get("/usuarios/", headers=auth(token)).status_code == 403


# ---------------------------------------------------------------------------
# Cadastro de professor pendente de aprovação
# ---------------------------------------------------------------------------

def _cadastrar_professor(client, email="prof.nova@teste.com"):
    res = client.post("/usuarios/", json={
        "nome": "Prof Nova", "email": email, "senha": "123456", "perfil": "professor"
    })
    assert res.status_code == 201, res.text
    return res.json()


def test_professor_se_cadastra_como_pendente_e_nao_entra(client):
    prof = _cadastrar_professor(client)
    assert prof["perfil"] == "professor"
    assert prof["status"] == "pendente"
    login = client.post("/auth/login", data={"username": "prof.nova@teste.com", "password": "123456"})
    assert login.status_code == 403
    assert login.json()["detail"] == "Cadastro aguardando aprovação da administração."


def test_admin_filtra_e_aprova_pendente(client, token_admin):
    prof = _cadastrar_professor(client)
    h = auth(token_admin)

    pendentes = client.get("/usuarios/?status=pendente", headers=h).json()
    assert [u["id"] for u in pendentes] == [prof["id"]]

    stats = client.get("/dashboard/estatisticas", headers=h).json()
    assert stats["usuarios_pendentes"] == 1

    res = client.post(f"/usuarios/{prof['id']}/aprovar", headers=h)
    assert res.status_code == 200 and res.json()["status"] == "ativo"
    # aprovar de novo não faz sentido
    assert client.post(f"/usuarios/{prof['id']}/aprovar", headers=h).status_code == 400

    login = client.post("/auth/login", data={"username": "prof.nova@teste.com", "password": "123456"})
    assert login.status_code == 200
    token = login.json()["access_token"]
    # professor aprovado já tem os poderes de professor
    assert client.get("/publicacoes/gestao", headers=auth(token)).status_code == 200


def test_admin_recusa_pendente_apagando_a_conta(client, token_admin):
    prof = _cadastrar_professor(client)
    h = auth(token_admin)
    assert client.delete(f"/usuarios/{prof['id']}/recusar", headers=h).status_code == 200
    assert client.get(f"/usuarios/{prof['id']}", headers=h).status_code == 404
    # o e-mail fica livre para um novo cadastro
    _cadastrar_professor(client)


def test_nao_recusa_conta_ativa(client, token_admin, criar_usuario):
    u = criar_usuario("Ativo", "ativo@teste.com", "senha123", "estudante")
    assert client.delete(f"/usuarios/{u.id}/recusar", headers=auth(token_admin)).status_code == 400


def test_so_admin_aprova_ou_recusa(client, token_professor, token_estudante):
    prof = _cadastrar_professor(client)
    for token in (token_professor, token_estudante):
        assert client.post(f"/usuarios/{prof['id']}/aprovar", headers=auth(token)).status_code == 403
        assert client.delete(f"/usuarios/{prof['id']}/recusar", headers=auth(token)).status_code == 403


def test_admin_cria_professor_ja_ativo(client, token_admin):
    res = client.post("/usuarios/", json={
        "nome": "Prof Direto", "email": "direto@teste.com", "senha": "123456", "perfil": "professor"
    }, headers=auth(token_admin))
    assert res.status_code == 201 and res.json()["status"] == "ativo"


def test_status_do_projeto(client, token_professor, classificacao):
    h = auth(token_professor)
    res = client.post("/projetos/", json={"nome": "P", **classificacao}, headers=h)
    assert res.status_code == 201 and res.json()["status"] == "em_andamento"
    pid = res.json()["id"]
    res = client.put(f"/projetos/{pid}", json={"status": "concluido"}, headers=h)
    assert res.status_code == 200 and res.json()["status"] == "concluido"
    assert client.put(f"/projetos/{pid}", json={"status": "qualquer"}, headers=h).status_code == 422


# ---------------------------------------------------------------------------
# Parecer do professor é interno
# ---------------------------------------------------------------------------

def _aprovada_com_parecer(client, token_estudante, token_professor):
    pub = criar_pub(client, token_estudante, "Com parecer")
    client.post(f"/publicacoes/{pub}/submeter", headers=auth(token_estudante))
    res = client.post(f"/publicacoes/{pub}/avaliar",
                      json={"acao": "aprovar", "parecer": "Muito bom, só revisar a bibliografia."},
                      headers=auth(token_professor))
    assert res.status_code == 200
    return pub


def test_visitante_nao_ve_parecer(client, token_estudante, token_professor):
    pub = _aprovada_com_parecer(client, token_estudante, token_professor)
    detalhe = client.get(f"/publicacoes/{pub}").json()
    assert detalhe["parecer_professor"] is None
    assert detalhe["avaliador_id"] is None
    lista = client.get("/publicacoes/").json()
    assert lista[0]["parecer_professor"] is None


def test_outro_estudante_nao_ve_parecer(client, token_estudante, token_estudante2, token_professor):
    pub = _aprovada_com_parecer(client, token_estudante, token_professor)
    detalhe = client.get(f"/publicacoes/{pub}", headers=auth(token_estudante2)).json()
    assert detalhe["parecer_professor"] is None


@pytest.mark.parametrize("quem", ["token_estudante", "token_professor", "token_admin"])
def test_autor_professor_e_admin_veem_parecer(request, client, quem, token_estudante, token_professor):
    pub = _aprovada_com_parecer(client, token_estudante, token_professor)
    token = request.getfixturevalue(quem)
    detalhe = client.get(f"/publicacoes/{pub}", headers=auth(token)).json()
    assert detalhe["parecer_professor"] == "Muito bom, só revisar a bibliografia."


def test_parecer_continua_salvo_no_banco(client, token_estudante, token_professor):
    """Esconder na resposta pública não pode apagar o parecer do banco."""
    pub = _aprovada_com_parecer(client, token_estudante, token_professor)
    client.get(f"/publicacoes/{pub}")          # visitante
    client.get("/publicacoes/")                # catálogo
    minhas = client.get("/publicacoes/minhas", headers=auth(token_estudante)).json()
    assert minhas[0]["parecer_professor"] == "Muito bom, só revisar a bibliografia."


# ---------------------------------------------------------------------------
# Regras de upload (RNF-06)
# ---------------------------------------------------------------------------

@pytest.fixture
def uploads_tmp(tmp_path, monkeypatch):
    """Grava os uploads dos testes numa pasta temporária."""
    from app.core.config import settings
    monkeypatch.setattr(settings, "UPLOADS_DIR", str(tmp_path))
    return tmp_path


@pytest.mark.parametrize("nome", ["virus.exe", "script.py", "texto.txt", "sem_extensao"])
def test_upload_rejeita_tipo_nao_permitido(client, token_estudante, uploads_tmp, nome):
    pub = criar_pub(client, token_estudante)
    res = client.post(f"/publicacoes/{pub}/produtos/", data=DECLARACAO, files={"arquivo": (nome, b"x", "application/octet-stream")},
                      headers=auth(token_estudante))
    assert res.status_code == 400
    assert "não permitido" in res.json()["detail"]
    assert list(uploads_tmp.iterdir()) == []  # nada foi gravado


@pytest.mark.parametrize("nome", ["slides.PPTX", "foto.jpg", "foto.jpeg", "planilha.xlsx", "pacote.zip"])
def test_upload_aceita_tipos_permitidos(client, token_estudante, uploads_tmp, nome):
    pub = criar_pub(client, token_estudante)
    res = client.post(f"/publicacoes/{pub}/produtos/", data=DECLARACAO, files={"arquivo": (nome, b"conteudo", "application/octet-stream")},
                      headers=auth(token_estudante))
    assert res.status_code == 201, res.text
    assert res.json()["nome_original"] == nome
    assert len(list(uploads_tmp.iterdir())) == 1


def test_upload_rejeita_arquivo_grande_e_vazio(client, token_estudante, uploads_tmp, monkeypatch):
    from app.core.config import settings
    monkeypatch.setattr(settings, "UPLOAD_MAX_MB", 1)
    pub = criar_pub(client, token_estudante)
    grande = b"0" * (1024 * 1024 + 1)
    res = client.post(f"/publicacoes/{pub}/produtos/", data=DECLARACAO, files={"arquivo": ("grande.pdf", grande, "application/pdf")},
                      headers=auth(token_estudante))
    assert res.status_code == 413
    res = client.post(f"/publicacoes/{pub}/produtos/", data=DECLARACAO, files={"arquivo": ("vazio.pdf", b"", "application/pdf")},
                      headers=auth(token_estudante))
    assert res.status_code == 400


def test_anexos_aparecem_no_detalhe_publico(client, token_estudante, token_professor, uploads_tmp):
    """RF-VIS-03: a publicação aprovada traz a lista de arquivos com o caminho para baixar."""
    h = auth(token_estudante)
    pub = criar_pub(client, token_estudante)
    client.post(f"/publicacoes/{pub}/produtos/", data=DECLARACAO, files={"arquivo": ("slides.pdf", b"%PDF", "application/pdf")}, headers=h)
    client.post(f"/publicacoes/{pub}/submeter", headers=h)
    client.post(f"/publicacoes/{pub}/avaliar", json={"acao": "aprovar"}, headers=auth(token_professor))

    produtos = client.get(f"/publicacoes/{pub}").json()["produtos"]  # visitante, sem login
    assert [p["nome_original"] for p in produtos] == ["slides.pdf"]
    assert produtos[0]["caminho_arquivo"].startswith("/static/uploads/")
    assert produtos[0]["tamanho_bytes"] == 4
