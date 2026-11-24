"""Recuperação de senha em modo de desenvolvimento (RF-GER-01, decisão D2-a):
código exibido no terminal do servidor, válido por 30 minutos e de uso único."""
from datetime import timedelta

import pytest

from app.api import usuarios as rotas_usuarios

EMAIL = "aluna@teste.com"


@pytest.fixture(autouse=True)
def limpar_codigos():
    rotas_usuarios.tokens_recuperacao.clear()
    yield
    rotas_usuarios.tokens_recuperacao.clear()


@pytest.fixture
def aluna(criar_usuario):
    return criar_usuario("Aluna", EMAIL, "senha123", "estudante")


def pedir_codigo(client, email=EMAIL):
    res = client.post("/usuarios/esqueci-senha", json={"email": email})
    assert res.status_code == 200
    return res


def codigo_gerado(email=EMAIL):
    return rotas_usuarios.tokens_recuperacao[email][0]


def redefinir(client, codigo, nova="novaSenha1", email=EMAIL):
    return client.post("/usuarios/redefinir-senha", json={"email": email, "token": codigo, "nova_senha": nova})


def entrar(client, senha, email=EMAIL):
    return client.post("/auth/login", data={"username": email, "password": senha})


def test_mesma_resposta_para_email_cadastrado_ou_nao(client, aluna):
    cadastrado = pedir_codigo(client).json()
    desconhecido = pedir_codigo(client, "ninguem@teste.com").json()
    assert cadastrado == desconhecido == {"mensagem": rotas_usuarios.MENSAGEM_CODIGO_GERADO}
    assert "ninguem@teste.com" not in rotas_usuarios.tokens_recuperacao


def test_codigo_aparece_no_terminal_do_servidor(client, aluna, capsys):
    pedir_codigo(client)
    saida = capsys.readouterr().out
    assert codigo_gerado() in saida
    assert "MODO DE DESENVOLVIMENTO" in saida


def test_codigo_certo_troca_a_senha(client, aluna):
    pedir_codigo(client)
    res = redefinir(client, codigo_gerado())
    assert res.status_code == 200
    assert entrar(client, "novaSenha1").status_code == 200
    assert entrar(client, "senha123").status_code != 200  # a antiga deixa de valer


def test_codigo_errado_e_recusado(client, aluna):
    pedir_codigo(client)
    res = redefinir(client, "codigo-errado")
    assert res.status_code == 400
    assert res.json()["detail"] == rotas_usuarios.MENSAGEM_CODIGO_INVALIDO
    assert entrar(client, "senha123").status_code == 200  # nada mudou


def test_codigo_vale_uma_vez(client, aluna):
    pedir_codigo(client)
    codigo = codigo_gerado()
    assert redefinir(client, codigo).status_code == 200
    assert redefinir(client, codigo, nova="outraSenha2").status_code == 400


def test_codigo_vencido_e_recusado(client, aluna):
    pedir_codigo(client)
    codigo, expira = rotas_usuarios.tokens_recuperacao[EMAIL]
    rotas_usuarios.tokens_recuperacao[EMAIL] = (codigo, expira - timedelta(minutes=31))
    assert redefinir(client, codigo).status_code == 400
    assert EMAIL not in rotas_usuarios.tokens_recuperacao  # vencido é descartado


def test_novo_pedido_substitui_o_codigo_anterior(client, aluna):
    pedir_codigo(client)
    antigo = codigo_gerado()
    pedir_codigo(client)
    novo = codigo_gerado()
    assert antigo != novo
    assert redefinir(client, antigo).status_code == 400
    assert redefinir(client, novo).status_code == 200


def test_senha_curta_e_recusada(client, aluna):
    pedir_codigo(client)
    assert redefinir(client, codigo_gerado(), nova="123").status_code == 422
    assert EMAIL in rotas_usuarios.tokens_recuperacao  # o código continua valendo
