def test_login_sucesso(client, criar_usuario):
    criar_usuario("Usuario Teste", "user@teste.com", "senha123", "bolsista")
    
    response = client.post(
        "/auth/login",
        data={"username": "user@teste.com", "password": "senha123"}
    )
    assert response.status_code == 200
    dados = response.json()
    assert "access_token" in dados
    assert dados["token_type"] == "bearer"


def test_login_credenciais_invalidas(client, criar_usuario):
    criar_usuario("Usuario Teste", "user@teste.com", "senha123", "bolsista")
    
    response = client.post(
        "/auth/login",
        data={"username": "user@teste.com", "password": "senha_errada"}
    )
    # Alterado de 400 para 401
    assert response.status_code == 401
    assert response.json()["detail"] == "E-mail ou senha incorretos"


def test_acesso_rota_protegida_sem_token(client):
    # Lista de categorias é pública; rota protegida (minhas publicações) exige token
    assert client.get("/categorias/").status_code == 200
    assert client.get("/publicacoes/minhas").status_code == 401