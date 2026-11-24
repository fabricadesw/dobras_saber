"""E-mail do autor fora das respostas a visitantes (LGPD: minimização de dados; rodada final, R4)."""
from tests.conftest import auth


def _publicacao_aprovada(client, token_professor, token_estudante, classificacao):
    """Cria projeto do professor e uma publicação do estudante, aprovada. Devolve o id."""
    res = client.post("/projetos/", json={"nome": "Projeto", **classificacao}, headers=auth(token_professor))
    assert res.status_code == 201, res.text
    res = client.post(
        "/publicacoes/",
        json={"tipo_produto": "artigo", "titulo": "Pub", "conteudo": "c", "projeto_id": res.json()["id"]},
        headers=auth(token_estudante),
    )
    assert res.status_code == 201, res.text
    pub = res.json()["id"]
    assert client.post(f"/publicacoes/{pub}/submeter", headers=auth(token_estudante)).status_code == 200
    assert client.post(f"/publicacoes/{pub}/avaliar", json={"acao": "aprovar"},
                       headers=auth(token_professor)).status_code == 200
    return pub


def test_catalogo_publico_nao_envia_email_do_autor(client, token_professor, token_estudante, classificacao):
    _publicacao_aprovada(client, token_professor, token_estudante, classificacao)
    itens = client.get("/publicacoes/").json()
    assert len(itens) == 1
    autor = itens[0]["autor"]
    assert autor["nome"] and autor["email"] is None


def test_catalogo_nao_envia_email_nem_para_quem_esta_logado(client, token_professor, token_estudante, classificacao):
    # O card do catálogo não precisa do e-mail: a rota pública nunca o envia
    _publicacao_aprovada(client, token_professor, token_estudante, classificacao)
    itens = client.get("/publicacoes/", headers=auth(token_estudante)).json()
    assert itens[0]["autor"]["email"] is None


def test_detalhe_para_visitante_sem_email(client, token_professor, token_estudante, classificacao):
    pub = _publicacao_aprovada(client, token_professor, token_estudante, classificacao)
    res = client.get(f"/publicacoes/{pub}")
    assert res.status_code == 200
    assert res.json()["autor"]["email"] is None
    assert res.json()["autor"]["nome"]


def test_detalhe_para_usuario_logado_com_email(client, token_professor, token_estudante, token_estudante2,
                                                classificacao):
    pub = _publicacao_aprovada(client, token_professor, token_estudante, classificacao)
    for token in (token_estudante, token_estudante2, token_professor):
        email = client.get(f"/publicacoes/{pub}", headers=auth(token)).json()["autor"]["email"]
        assert email and "@" in email


def test_fila_de_revisao_mantem_email(client, token_professor, token_estudante, classificacao):
    res = client.post("/projetos/", json={"nome": "Projeto", **classificacao}, headers=auth(token_professor))
    pid = res.json()["id"]
    pub = client.post("/publicacoes/", json={"tipo_produto": "artigo", "titulo": "P", "conteudo": "c",
                                             "projeto_id": pid}, headers=auth(token_estudante)).json()["id"]
    client.post(f"/publicacoes/{pub}/submeter", headers=auth(token_estudante))
    fila = client.get("/publicacoes/pendentes", headers=auth(token_professor)).json()
    assert fila and fila[0]["autor"]["email"]
