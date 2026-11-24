# Checkpoint do desenvolvimento — Dobras do Saber

**Data:** 22/10/2026 · **Responsável:** Lucas Cantanhede Guerra
**Situação:** fase 2 (painel) concluída até a Etapa 5; Etapa 6 (Publicações) pendente.
Backend com **51 testes automatizados passando**. Frontend validado manualmente a cada etapa (prints).

---

## 1. O que foi feito

| # | Entrega | Resultado |
|---|---------|-----------|
| 0 | **Correção do bug original** | O Flutter não recebia publicações: o model `Projeto` (coluna `titulo`) não batia com o schema (`nome`, `data_criacao`), e qualquer publicação vinculada a projeto derrubava `GET /publicacoes/` com erro 500. O Flutter escondia o erro e mostrava lista vazia. |
| F1 | **Perfis e permissões** | Enum de perfis (`administrador`, `professor`, `estudante`) com conversão de nomes antigos; permissões aplicadas em todas as rotas; catálogo público só com aprovadas; rotas `/publicacoes/minhas` e `/publicacoes/gestao`. |
| E1 | **Estrutura e navegação** | Catálogo aberto a visitantes (RF-VIS-01); botão **Painel** com menu lateral (gaveta no celular) por perfil; "Acessar Material" abre o detalhe. |
| E2 | **Dashboard** | Números reais de `/dashboard/estatisticas`; fila de revisão com atalho; removido o "1.435 downloads" fictício. |
| E3 | **Usuários** | Cadastro público: estudante ativo na hora, professor **pendente** até o admin aprovar; tela de gestão com busca, filtros, aprovar/recusar, novo usuário, editar, desativar/reativar. |
| E4 | **Categorias** | CRUD no painel; exclusão bloqueada se houver publicações; filtros da home vindos do banco. |
| E5 | **Projetos** | CRUD no painel (admin e professor; excluir só admin); situação do projeto validada; filtro "Modalidade" removido da home. |

### Decisões tomadas com o autor
1. **O admin não aprova publicações** — a decisão acadêmica é do professor (RN-07).
2. **Excluir usuário = desativar** (exclusão lógica), para preservar o autor das publicações.
3. **Professor se cadastra sozinho e fica pendente** até a aprovação do admin; **recusar apaga** a conta pendente.
4. **Regra de e-mail institucional adiada** (não implementada).
5. **Categorias e projetos em uso não podem ser excluídos** (a API responde 409 com a explicação).
6. **Filtro "Modalidade" removido** — as categorias Ensino / Pesquisa / Extensão cumprem esse papel.

---

## 2. Métricas

| Métrica | Início (zip de 21/10) | Agora | Variação |
|---------|----------------------:|------:|---------:|
| Arquivos Dart (`frontend/lib`) | 25 | 32 | +7 |
| Linhas de código Dart (sem linhas em branco) | 2.757 | 5.328 | +93% |
| Arquivos Python (`app/` + `scripts/`) | 23 | 28 | +5 |
| Linhas de código Python (app) | 980 | 1.483 | +51% |
| Rotas da API | 28 | 36 | +8 |
| Testes automatizados do backend | 6 | **51** | +45 |
| Linhas de teste | 141 | 470 | +233% |
| Testes passando | 6/6 | **51/51** | — |

### Cobertura dos requisitos do TCC (seção 3.4 / 3.5)

Legenda: ✅ atendido · 🟡 parcial · ❌ não iniciado

| Requisito | Situação | Observação |
|-----------|:-------:|------------|
| RF-ADM-01 Gerenciar usuários | ✅ | Cadastrar, consultar, editar, desativar, reativar, aprovar pendentes |
| RF-ADM-02 Perfis, categorias e parâmetros | 🟡 | Perfis e categorias ✅; "parâmetros" não definidos |
| RF-ADM-03 Consultar projetos, produtos e estados | ✅ | Dashboard + lista de gestão |
| RF-GER-01 Login, logout e recuperação | 🟡 | Recuperação de senha só no backend, com e-mail simulado e sem tela |
| RF-PRO-01 Professor cadastra/edita projetos | ✅ | Falta vincular o professor responsável ao projeto |
| RF-PRO-02 Analisar: aprovar, reprovar, ajustes | 🟡 | Aprovar e devolver ✅; "reprovar" não existe |
| RF-PRO-03 Editar ou arquivar publicações | 🟡 | Edição só na API (tela na Etapa 6); arquivar ❌ |
| RF-EST-01 Cadastro de estudantes | ✅ | Regras institucionais adiadas |
| RF-EST-02 Cadastrar produto vinculado a projeto e professor | 🟡 | Projeto é opcional; sem professor responsável; upload sem tela |
| RF-EST-03 Editar rascunho/devolvida | 🟡 | API ✅; tela de edição na Etapa 6 |
| RF-EST-04 Acompanhar estado das submissões | ✅ | "Minhas publicações" |
| RF-VIS-01 Consulta pública sem login | ✅ | |
| RF-VIS-02 Busca e filtros (categoria, projeto, tipo) | 🟡 | Busca e categoria ✅; projeto e tipo ❌ |
| RF-VIS-03 Detalhes, links e download | 🟡 | Detalhe ✅; arquivos e links não aparecem |
| RN-01 Produto vinculado a projeto e responsável | 🟡 | Vínculo opcional; sem responsável |
| RN-02 Avaliação do professor antes de publicar | ✅ | |
| RN-03 Só aprovados são públicos | ✅ | Garantido no backend e coberto por testes |
| RN-04 Devolvidos podem ser editados e reenviados | ✅ | |
| RN-05 Alteração relevante exige nova avaliação | 🟡 | Gestor edita aprovada sem nova avaliação |
| RN-06 Arquivados saem da consulta pública | ❌ | Status "arquivado" não existe |
| RN-07 Decisão acadêmica é do professor | ✅ | Admin não avalia |
| RN-08 Arquivos só com autorização de divulgação | ❌ | |

**Resumo:** RF — 6 ✅, 8 🟡, 0 ❌ · RN — 4 ✅, 2 🟡, 2 ❌.

---

## 3. Riscos e pendências técnicas

| Prioridade | Item | Por quê |
|:---------:|------|---------|
| 🔴 Alta | **`.env`, `venv/` e `__pycache__/` estão versionados no Git** (`backend/.gitignore` está vazio) | O `.env` tem a `SECRET_KEY` e a senha do banco. Se o repositório for público, qualquer pessoa pode gerar tokens válidos. Remover do Git, criar `.gitignore` e trocar a chave. |
| 🟠 Média | `SECRET_KEY` fixa também no `config.py` | Mesmo motivo; deve vir só do `.env`. |
| 🟠 Média | `frontend/test/widget_test.dart` é o teste padrão do contador | `flutter test` falha; precisa ser substituído. |
| 🟠 Média | Upload sem validação de tipo/tamanho (RNF-06) e sem tela | Risco de arquivos indevidos; produtos não aparecem no detalhe. |
| 🟡 Baixa | Selo "aprovado" nos cards do catálogo | No catálogo público é sempre "aprovado"; não informa nada. |
| 🟡 Baixa | Texto do TCC cita React/TypeScript/Axios | O sistema é em Flutter; atualizar a seção 3.3 e a Figura 1. |
| 🟡 Baixa | `docs/Requisitos.md` desatualizado | Os RFs do TCC (PDF) são mais completos que os do arquivo. |
| 🟡 Baixa | Tokens de recuperação de senha em memória | Somem ao reiniciar o servidor. |

---

## 4. Roteiro de testes manuais

Antes de começar: `pytest` (esperado **51 passed**), uvicorn rodando e `flutter run`.
Contas necessárias: 1 admin, 1 professor e 2 estudantes (A e B).
Marque `[x]` em cada item que se comportar como esperado e anote o que falhar.

### 4.1 Visitante (sem login)
- [ ] O app abre direto no catálogo, com o botão **Entrar** no topo.
- [ ] Só aparecem publicações **aprovadas**.
- [ ] Filtros de categoria vêm do banco, com contagem; a busca filtra por título, resumo e autor.
- [ ] **Acessar Material** abre o detalhe; não aparecem botões de submeter ou avaliar.
- [ ] Com a janela menor que 900 px, o layout se adapta.

### 4.2 Cadastro e login
- [ ] Cadastro como **Estudante** → "Você já pode entrar" → o login funciona.
- [ ] Cadastro como **Professor** → aviso de aprovação → o login responde "Cadastro aguardando aprovação da administração."
- [ ] Cadastro com e-mail já existente → mensagem de erro aparece.
- [ ] Senha errada → mensagem de erro; o aviso de sucesso não fica preso em outras telas.
- [ ] Depois de entrar, volta ao catálogo com o botão **Painel**; **Sair** retorna ao modo visitante.

### 4.3 Estudante (A)
- [ ] O menu do painel tem só **Minhas publicações** e **Nova publicação**.
- [ ] Nova publicação → salva como rascunho e aparece em "Minhas publicações".
- [ ] Os filtros de status funcionam (Rascunho, Submetido, Em correção, Aprovado).
- [ ] No detalhe do próprio rascunho aparece **Submeter para Revisão** → o status vira "Submetido".
- [ ] A publicação não aparece no catálogo público enquanto não for aprovada.
- [ ] O estudante **B** não vê as publicações de A em "Minhas publicações".

### 4.4 Professor
- [ ] Menu: Dashboard, Fila de revisão, Publicações, Projetos (sem Usuários e Categorias).
- [ ] O Dashboard mostra a submissão do estudante na fila.
- [ ] **Fila de revisão** lista só as submetidas.
- [ ] **Devolver** sem parecer → erro; com parecer → status "Em correção".
- [ ] O estudante vê o parecer, consegue reenviar, e o professor **Aprova** → a publicação aparece no catálogo.
- [ ] Projetos: cria e edita, mas **não** vê o botão Excluir.

### 4.5 Administrador
- [ ] Menu: Dashboard, Usuários, Categorias, Projetos, Publicações.
- [ ] O Dashboard mostra o card de **cadastros pendentes** → leva a Usuários filtrado.
- [ ] **Aprovar** professor pendente → ele passa a conseguir entrar.
- [ ] **Recusar** pendente → a conta some (o e-mail fica livre para novo cadastro).
- [ ] **Novo usuário** com perfil Professor → conta já ativa.
- [ ] **Editar**: promover estudante a professor; trocar senha; senha em branco mantém a atual.
- [ ] **Desativar** (pede confirmação) → o usuário não entra mais; **Reativar** → volta a entrar.
- [ ] Não há botão Desativar na própria conta.
- [ ] Categorias: criar, editar, nome duplicado dá erro, excluir em uso é bloqueado.
- [ ] Projetos: criar, editar situação, filtrar; excluir com publicações é bloqueado; sem publicações, exclui.
- [ ] Publicações: vê todas; **não** aparecem os botões Aprovar/Devolver (RN-07).
- [ ] O atalho "Aguardando avaliação" do Dashboard abre Publicações filtrada em "Submetido".

### 4.6 Verificações cruzadas
- [ ] Os números do Dashboard batem com o que está nas listas.
- [ ] Depois de visitar o painel e voltar, o catálogo **não** mostra rascunhos.
- [ ] Com o backend desligado, as telas mostram mensagem de erro e "Tentar novamente" em vez de ficarem em branco.

---

## 5. Próximos passos sugeridos
1. **Etapa 6 — Publicações:** edição pelo formulário, exclusão por perfil, vínculo obrigatório com projeto (RN-01) e selo do card.
2. **Segurança do repositório:** `.gitignore`, remover `.env`/`venv`/`__pycache__` do Git e trocar a `SECRET_KEY`.
3. **Arquivos:** upload com validação e exibição/download no detalhe (RF-VIS-03, RNF-06).
4. **Arquivamento** (RN-06, RF-PRO-03) e **filtro por projeto** no catálogo (RF-VIS-02).
5. **Atualizar o texto do TCC** (Flutter no lugar de React) e o `docs/Requisitos.md`.
