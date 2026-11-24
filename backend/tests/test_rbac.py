"""R13: os tipos de projeto (categorias) são fixos — ninguém cria, altera ou exclui, nem o administrador."""
import pytest


@pytest.mark.parametrize("perfil", ["token_estudante", "token_professor", "token_admin"])
def test_ninguem_cria_altera_ou_exclui_categoria(client, request, perfil):
    headers = {"Authorization": f"Bearer {request.getfixturevalue(perfil)}"}
    cat_id = client.get("/categorias/").json()[0]["id"]
    assert client.post("/categorias/", json={"nome": "Nova"}, headers=headers).status_code == 405
    assert client.put(f"/categorias/{cat_id}", json={"nome": "Outro"}, headers=headers).status_code == 405
    assert client.delete(f"/categorias/{cat_id}", headers=headers).status_code == 405
    assert len(client.get("/categorias/").json()) == 4  # nada mudou
