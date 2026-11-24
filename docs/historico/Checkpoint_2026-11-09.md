# Checkpoint do desenvolvimento — Dobras do Saber

**Data:** 09/11/2026 · **Responsável:** Lucas Cantanhede Guerra
**Checkpoint anterior:** `Checkpoint_2026-10-22.md` (fase 2 do painel concluída até a Etapa 5)
**Situação:** classificação de projetos por tipo e Áreas do Conhecimento do CNPq concluída (Entregas 1 e 2).
Backend com **78 testes automatizados passando**.

---

## 1. O que foi feito desde 22/10

| Data | Entrega | Resultado |
|------|---------|-----------|
| 03/11 | **Parecer do professor restrito** | O parecer só é enviado pela API ao autor, aos professores e ao admin. Visitantes e outros estudantes recebem a publicação sem o parecer (ele continua salvo no banco). |
| 03/11 | Edição de publicações e anexos — **revertida** | Botão Editar, Salvar/Enviar, anexos e validação de upload foram implementados e, a pedido do autor, **desfeitos** no mesmo dia (conflito do `file_picker` com o `flutter_secure_storage` e tela branca por cache). O projeto voltou exatamente ao estado anterior. Fica pendente replanejar (ver seção 5). |
| 08/11 | **Classificação — Entrega 1** | Tabela oficial do CNPq importada (1.335 itens). Projeto passa a exigir **tipo** (Ensino, Pesquisa, Extensão, Indissociável) e **área do conhecimento até o último nível disponível**. Painel de Projetos com seletor em cascata e aviso de projetos pendentes. Migração do banco sem perda de dados. |
| 08/11 | **Classificação — Entrega 2** | Publicação passa a exigir projeto (RN-01) e **herda o tipo** dele. Formulário do estudante com "Encontre o projeto" (busca, tipo, grande área, área). Catálogo com filtros **Tipo** e **Área do conhecimento** em cascata; cards mostram Tipo + Área. |

### Decisões tomadas com o autor neste período
1. **Parecer é interno**: visível só para autor, professores e administradores.
2. **Tipos de projeto**: Ensino, Pesquisa, Extensão e **Indissociável** (projetos que integram os três).
3. **A classificação pertence ao projeto**; a publicação herda tipo e área. Se o tipo do projeto mudar, as publicações acompanham.
4. **Área obrigatória até o último nível que existir** no ramo. Ex.: "Educação Física" termina na Área (não tem subáreas); "Engenharia de Software" vai até a Especialidade.
5. **O código CNPq de 8 dígitos é guardado** (identificador único e oficial, carrega a hierarquia e permite filtrar qualquer nível pelo prefixo); o usuário escolhe sempre pelos nomes.
6. **Uma área principal por projeto.**
7. **Só projetos classificados e em andamento** recebem publicações novas; publicações antigas mantêm seu projeto mesmo se ele for concluído.
8. **Catálogo**: cascata até Subárea; Especialidade fica de fora da barra lateral (872 itens) e é encontrada pela busca. Só aparecem itens com publicações.
9. **Selo "aprovado" removido dos cards** (no catálogo público tudo é aprovado); no lugar, Tipo + Área.
10. **Fluxo de trabalho**: antes de gravar qualquer arquivo, o assistente mostra a lista exata e aguarda autorização; o autor faz `git commit` antes de cada etapa.

---

## 2. Métricas

| Métrica | 21/10 (início) | 22/10 (checkpoint 1) | **09/11 (agora)** |
|---------|---------------:|---------------------:|------------------:|
| Arquivos Dart (`frontend/lib`) | 25 | 32 | **35** |
| Linhas de código Dart (sem linhas em branco) | 2.757 | 5.328 | **6.237** |
| Arquivos Python (`app/` + `scripts/`) | 23 | 28 | **32** |
| Linhas de código Python (`app/` + `scripts/` + `main.py`) | 980 | 1.483 | **1.920** |
| Rotas da API | 28 | 36 | **39** |
| Testes automatizados do backend | 6 | 51 | **78** |
| Linhas de teste | 141 | 470 | **778** |
| Itens da tabela CNPq no banco | — | — | **1.335** (9 / 88 / 366 / 872) |

### Cobertura dos requisitos do TCC

Legenda: ✅ atendido · 🟡 parcial · ❌ não iniciado · ⬆ mudou desde o checkpoint anterior

| Requisito | Situação | Observação |
|-----------|:-------:|------------|
| RF-ADM-01 Gerenciar usuários | ✅ | |
| RF-ADM-02 Perfis, categorias e parâmetros | 🟡 | Perfis, categorias/tipos e tabela CNPq ✅; "parâmetros" não definidos |
| RF-ADM-03 Consultar projetos, produtos e estados | ✅ | Agora com filtros por tipo, área e classificação pendente |
| RF-GER-01 Login, logout e recuperação | 🟡 | Recuperação de senha só no backend, sem tela |
| RF-PRO-01 Professor cadastra/edita projetos | ✅ ⬆ | Com classificação obrigatória; falta o professor responsável |
| RF-PRO-02 Aprovar, reprovar, solicitar ajustes | 🟡 | Aprovar e devolver ✅; "reprovar" não existe |
| RF-PRO-03 Editar ou arquivar publicações | 🟡 | Edição só pela API; arquivamento ❌ |
| RF-EST-01 Cadastro de estudantes | ✅ | |
| RF-EST-02 Produto vinculado a projeto e professor | 🟡 ⬆ | Projeto obrigatório ✅ (com busca por filtros); professor responsável ❌; upload sem tela |
| RF-EST-03 Editar rascunho/devolvida | 🟡 | API ✅; tela de edição revertida em 03/11 |
| RF-EST-04 Acompanhar estado das submissões | ✅ | |
| RF-VIS-01 Consulta pública sem login | ✅ | |
| RF-VIS-02 Busca e filtros (categoria, projeto, tipo) | 🟡 ⬆ | Busca, tipo e área do conhecimento ✅; filtro por projeto ❌ na tela (existe na API) |
| RF-VIS-03 Detalhes, links e download | 🟡 | Detalhe com projeto, tipo e área ✅; arquivos não aparecem |
| RN-01 Produto vinculado a projeto e responsável | 🟡 ⬆ | Projeto obrigatório ✅; responsável ❌ |
| RN-02 Avaliação antes de publicar | ✅ | |
| RN-03 Só aprovados são públicos | ✅ | |
| RN-04 Devolvidos podem ser editados e reenviados | ✅ | Pela API; falta a tela de edição |
| RN-05 Alteração relevante exige nova avaliação | 🟡 | |
| RN-06 Arquivados saem da consulta pública | ❌ | |
| RN-07 Decisão acadêmica é do professor | ✅ | |
| RN-08 Arquivos só com autorização de divulgação | ❌ | |

**Resumo:** RF — 6 ✅, 8 🟡, 0 ❌ · RN — 4 ✅, 2 🟡, 2 ❌ (mesmos totais, com avanço dentro dos parciais RF-EST-02, RF-VIS-02 e RN-01).

**Requisitos novos a registrar no texto do TCC** (não constavam na versão original):
- **Classificação de projetos** por tipo (Ensino, Pesquisa, Extensão, Indissociável) e pela Tabela de Áreas do Conhecimento do CNPq, obrigatória até o último nível disponível.
- **Herança da classificação** pela publicação a partir do projeto.
- **Confidencialidade do parecer**: visível apenas ao autor, professores e administradores.

---

## 3. Riscos e pendências técnicas

| Prioridade | Item | Situação |
|:---------:|------|---------|
| 🔴 Alta | `.env`, `venv/` e `__pycache__/` versionados no Git (`backend/.gitignore` vazio) | **Verificar** se já foi corrigido; até lá, usar `git add` com pastas específicas. Trocar a `SECRET_KEY` se o repositório for público. |
| 🟠 Média | Tela de **edição de publicação** inexistente (aluno não corrige devolvidas pela interface) | Pendente desde a reversão de 03/11. |
| 🟠 Média | Upload sem validação de tipo/tamanho (RNF-06) e sem tela | Pendente (validação também foi revertida). |
| 🟠 Média | `frontend/test/widget_test.dart` é o teste padrão do contador | `flutter test` falha. |
| 🟡 Baixa | Contagens da barra lateral do catálogo usam as publicações carregadas (até 50 por página) | Suficiente hoje; com acervo grande, mover a contagem para a API. |
| 🟡 Baixa | Tabela CNPq é a versão de 30/06/2025 | Se o CNPq publicar nova versão, regenerar `data/areas_cnpq.json`. |
| 🟡 Baixa | Texto do TCC cita React/TypeScript | Atualizar para Flutter e incluir a classificação CNPq. |

---

## 4. Roteiro de testes manuais desta etapa

Pré-requisitos: `pytest` → **78 passed**; uvicorn com o venv ativo; `flutter run -d chrome`.

### 4.1 Parecer do professor
- [ ] Sem login, uma publicação aprovada com parecer **não** mostra o quadro do parecer.
- [ ] O autor, o professor e o admin **veem** o parecer da mesma publicação.

### 4.2 Projetos (admin e professor)
- [ ] Projetos antigos aparecem com o aviso **"classificação pendente"**.
- [ ] Salvar sem tipo ou sem área completa → mensagem de erro.
- [ ] Cascata completa: Exatas → Ciência da Computação → Metodologia e Técnicas da Computação → Engenharia de Software.
- [ ] Cascata curta: Ciências da Saúde → Educação Física → "Classificação completa" e salva.
- [ ] Filtros: Tipo, situação, "Classificação pendente" e busca por nome de área.
- [ ] Alterar o tipo de um projeto → as publicações dele mostram o novo tipo.
- [ ] Excluir uma categoria usada como tipo de projeto → bloqueado.

### 4.3 Nova publicação (estudante)
- [ ] Salvar sem projeto → caixa vermelha "Escolha o projeto".
- [ ] Só aparecem projetos classificados e em andamento.
- [ ] Filtros Tipo / Grande área / Área e busca reduzem a lista; "Limpar filtros" restaura.
- [ ] Projeto escolhido mostra tipo e área, com botão "Trocar".

### 4.4 Catálogo (visitante)
- [ ] Barra lateral com **TIPO** e **ÁREA DO CONHECIMENTO** (só itens com publicações, com contagem).
- [ ] Grande área → abre Áreas → abre Subáreas; clicar de novo desfaz.
- [ ] Busca por especialidade (ex.: "engenharia de software") encontra as publicações.
- [ ] Cards com Tipo + Área; detalhe com projeto, tipo e caminho da área.

---

## 5. Próximos passos sugeridos
1. **Segurança do repositório** (se ainda não feito): `.gitignore`, remover `.env`/`venv`/`__pycache__` do Git, trocar a `SECRET_KEY`.
2. **Edição de publicação — replanejada em partes menores**: primeiro só a edição de texto (sem pacote novo); depois os anexos, testando a compatibilidade do `file_picker` 13 antes de gravar.
3. **Professor responsável pelo projeto** (completa RN-01 e RF-EST-02).
4. **Arquivamento** (RN-06, RF-PRO-03) e **filtro por projeto** no catálogo (RF-VIS-02).
5. **Atualizar o texto do TCC**: Flutter no lugar de React, classificação CNPq e confidencialidade do parecer.
