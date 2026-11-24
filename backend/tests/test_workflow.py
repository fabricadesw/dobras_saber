def test_fluxo_completo_workflow_publicacao(client, token_bolsista, token_professor, projeto_padrao):
    headers_bolsista = {"Authorization": f"Bearer {token_bolsista}"}
    headers_professor = {"Authorization": f"Bearer {token_professor}"}

    # 1. Bolsista cria a publicação (Inicia como 'rascunho')
    res_criar = client.post(
        "/publicacoes/",
        json={
            "titulo": "Artigo de Extensão Computacional",
            "resumo": "Resumo do trabalho",
            "conteudo": "Conteúdo completo...",
            "projeto_id": projeto_padrao,
            "tipo_produto": "artigo",
        },
        headers=headers_bolsista
    )
    assert res_criar.status_code == 201
    pub_id = res_criar.json()["id"]
    assert res_criar.json()["status"] == "rascunho"

    # 2. Bolsista submete para revisão do professor
    res_submeter = client.post(f"/publicacoes/{pub_id}/submeter", headers=headers_bolsista)
    assert res_submeter.status_code == 200
    assert res_submeter.json()["status"] == "submetido"

    # 3. Professor avalia e devolve para correção
    res_devolver = client.post(
        f"/publicacoes/{pub_id}/avaliar",
        json={"acao": "devolver", "parecer": "Adicionar conclusões na introdução."},
        headers=headers_professor
    )
    assert res_devolver.status_code == 200
    assert res_devolver.json()["status"] == "em_correcao"
    assert res_devolver.json()["parecer_professor"] == "Adicionar conclusões na introdução."

    # 4. Bolsista re-submete após ajuste
    res_resubmeter = client.post(f"/publicacoes/{pub_id}/submeter", headers=headers_bolsista)
    assert res_resubmeter.status_code == 200
    assert res_resubmeter.json()["status"] == "submetido"

    # 5. Professor avalia e aprova a publicação
    res_aprovar = client.post(
        f"/publicacoes/{pub_id}/avaliar",
        json={"acao": "aprovar", "parecer": "Aprovado sem ressalvas."},
        headers=headers_professor
    )
    assert res_aprovar.status_code == 200
    assert res_aprovar.json()["status"] == "aprovado"