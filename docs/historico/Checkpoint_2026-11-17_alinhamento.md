# Checkpoint do desenvolvimento — Dobras do Saber

**Data:** 17/11/2026 · **Responsável:** Lucas Cantanhede Guerra
**Checkpoint anterior:** `Checkpoint_2026-11-09_projetos.md` (equipe do projeto e arquivamento, Etapas 1 a 4)
**Situação:** rodada de **alinhamento entre o texto do TCC e o software** concluída (decisões D1–D6 e etapas E1–E8),
mais os testes automatizados do frontend (T1–T3). Referência dos requisitos: Quadros 4, 5 e 6 revisados
(`Alinhamento_TCC_software.md`), com os identificadores novos RF-ADM-04, RF-PRO-04 a 06, RN-09 a 13 e a nova RN-14.
Backend com **162 testes** e frontend com **108 testes** automatizados.

---

## 1. O que foi feito desde 09/11

### 1.1 Testes automatizados do frontend (16/11)
| Etapa | Entrega |
|---|---|
| **T1** | 33 testes de **unidade**: modelos (Projeto, Publicação, Produto), regras de equipe (`ehMembro`, `professorPodeAtuar`, transição), perfis, status e Áreas do CNPq. |
| **T2** | 25 testes de **widget** com API simulada (`MockClient`) e login simulado: botões do detalhe por perfil e situação; tela de Projetos por papel na equipe. |
| **T3** | 21 testes de widget: catálogo (filtro por projeto, tipo, busca), formulário (projeto obrigatório, Salvar × Enviar) e fila de revisão. |

Rodam sem API e sem navegador: `flutter test test/unit test/widget`. T4 (GitHub Actions) e T5 (integração) ficaram para o futuro.

### 1.2 Alinhamento TCC × software (16–17/11)
| Etapa | Entrega | Requisito |
|---|---|---|
| **E1** | Acessibilidade do Flutter Web ligada (`ensureSemantics`); contraste WCAG corrigido (verde `#00843A`, texto escuro nos selos de status); rótulos em botões só de ícone e no logotipo; **testes automáticos de contraste** (≥ 4,5:1). | RNF-05 |
| **E2** | `requirements.txt` completo (`pydantic-settings`; `passlib` removido); `requirements-dev.txt`; **CORS restrito por configuração** (lista do `.env` + localhost em qualquer porta; sem `*`, sem credenciais); `.env.example`. | RNF-03 |
| **E3** | **Registro de erros** em `backend/logs/erros.log` com rotação (5xx e exceções; sem senhas, tokens, parâmetros de URL ou IP); mensagem amigável no erro interno; `docs/Backup_e_recuperacao.md`. | RNF-08, RNF-09 |
| **E4** | **Recuperação de senha** em dois passos no app; código **válido por 30 min, uso único**, exibido no terminal do servidor (modo de desenvolvimento); nova senha ≥ 6 caracteres. | RF-GER-01 |
| **E5** | Campo opcional **"Instruções de uso"** (até 5.000 caracteres): formulário, seção no detalhe, busca. Coluna nova sem perda de dados. | 3.3 |
| **E6** | **Não realizada**: a decisão D4 foi revista para "manter e registrar como limitação" após o debate das opções. | RN-03 |
| **E7a/b** | **Tipo de produto** (lista fixa: 20 tipos do FORPROEX, 2007, Quadro 9 + "Material didático"): obrigatório em publicações novas e editadas; antigas ficam "pendentes" até a edição; definição exibida no formulário; etiqueta no card e no detalhe; filtro "TIPO DE PRODUTO" no catálogo (a seção "TIPO" virou "TIPO DE PROJETO"); rota `GET /tipos-produto/`. | RN-14, RF-VIS-02, 3.3 |
| **E8** | Roteiro de 15 itens em navegadores (`docs/Teste_navegadores.md`): **Firefox 159.0 aprovado em Linux e Windows**; Chrome ao longo do desenvolvimento; Edge pendente. | RNF-01 |

---

## 2. Decisões D1–D6 e ajustes no texto do TCC

| # | Tema | Decisão | Ajuste no texto do TCC |
|---|---|---|---|
| D1 | Autoavaliação (RN-02, RN-07) | **Manter**: o professor da equipe pode avaliar a própria publicação. | Limitação: *"O sistema não impede que um professor da equipe avalie um produto de sua própria autoria; a imparcialidade nesses casos depende da conduta institucional."* |
| D2 | Recuperação de senha (RF-GER-01) | **(a) agora**, em modo de desenvolvimento; **(a2) futuro**, envio por e-mail. | *"A recuperação de acesso foi implementada em modo de desenvolvimento: o código de redefinição, válido por 30 minutos e de uso único, é exibido no registro do servidor; o envio por e-mail está previsto como trabalho futuro."* |
| D3 | Registro de erros (RNF-08) | **Implementar** (E3) + guia de backup. | RNF-08 fica como está. Pode citar `docs/Backup_e_recuperacao.md` (implantação/apêndice). |
| D4 | Arquivos sem permissão (RN-03) | **Revista: manter e registrar como limitação** (opções A–D estudadas; reabrir se os testes mostrarem necessidade). | RN-03 atendida **na interface**. Limitação: *"os arquivos anexados são protegidos por endereços aleatórios não divulgados publicamente; endereços obtidos anteriormente continuam válidos após o arquivamento do produto. O download por rota com controle de acesso está previsto como trabalho futuro."* Figura 2 não muda por causa da D4. |
| D5 | Instruções de uso (3.3) | **Campo opcional** (E5). | 3.3 fica como está; modelo de dados ganha "instruções de uso (opcional)"; RF-VIS-02 pode citar a busca nas instruções. |
| D6 | Tipo de produto (FORPROEX) | **Implementado** (E7), lista fixa, pendente nas antigas, nomes "Tipo de projeto" e "Tipo de produto". | **RN-14 nova**: *"Todo produto deve ser classificado por um tipo de produto (Quadro 2), além de herdar o tipo e a área do conhecimento do projeto."* Conferir se o **Quadro 2** traz os 20 nomes do Quadro 9 do FORPROEX + "Material didático". Modelo de dados: atributo "tipo de produto". |

---

## 3. Métricas

| Métrica | 21/10 | 22/10 | 09/11 manhã | 09/11 (edição) | 09/11 (projetos) | **17/11 (agora)** |
|---|--:|--:|--:|--:|--:|--:|
| Arquivos Dart (`frontend/lib`) | 25 | 32 | 35 | 35 | 36 | **39** |
| Linhas de código Dart (sem linhas em branco) | 2.757 | 5.328 | 6.237 | 6.692 | 7.730 | **8.311** |
| Arquivos Python (`app/` + `scripts/`) | 23 | 28 | 32 | 33 | 34 | **37** |
| Linhas de código Python (`app/` + `scripts/` + `main.py`) | 980 | 1.483 | 1.920 | 1.928 | 2.377 | **2.605** |
| Rotas da API | 28 | 36 | 39 | 39 | 47 | **48** |
| Testes automatizados do backend | 6 | 51 | 78 | 89 | 129 | **162** |
| Linhas de teste do backend | 141 | 470 | 778 | 1.062 | 1.717 | **2.187** |
| Testes automatizados do frontend | 0 | 0 | 0 | 0 | 0 | **108** (unidade 39 · widget 69) |
| Linhas de teste do frontend | — | — | — | — | — | **1.475** |

Banco nesta rodada: colunas `publicacoes.instrucoes_uso` e `publicacoes.tipo_produto`, criadas ao iniciar o backend, sem perda de dados.
Contagem do frontend: 108 testes escritos; o autor confirmou 98 passando após a E5 e o uso correto das telas da E7b —
**confirmar 108 com `flutter test test/unit test/widget`**.

---

## 4. Cobertura dos requisitos (Quadros 4, 5 e 6 revisados)

Legenda: ✅ atendido · ✅* atendido com ressalva registrada · 🟡 parcial · ❌ não atendido

### Quadro 4 – Requisitos funcionais
| Requisito | Situação | Evidência / observação |
|---|:-:|---|
| RF-ADM-01 Usuários: cadastrar, consultar, editar, desativar, reativar, perfis, aprovar/recusar professores | ✅ | Painel → Usuários; testes de permissões |
| RF-ADM-02 Categorias da classificação dos projetos | ✅ | Painel → Categorias (tipos de projeto) |
| RF-ADM-03 Consultar projetos, produtos, estados e estatísticas | ✅ | Painel, Dashboard (inclui arquivadas) |
| RF-ADM-04 Definir e trocar o coordenador | ✅ | Diálogo Equipe → Definir/Trocar; `test_equipe.py` |
| RF-GER-01 Autenticação, sessão e recuperação de acesso | ✅* | Recuperação em modo de desenvolvimento (D2) |
| RF-PRO-01 Cadastrar projetos classificados; coordenador edita | ✅ | Classificação CNPq obrigatória; edição só coordenador/admin |
| RF-PRO-02 Equipe analisa: aprovar ou devolver com parecer | ✅ | Fila de revisão por equipe; parecer obrigatório ao devolver |
| RF-PRO-03 Equipe edita, arquiva (motivo) e exclui | ✅ | Estado "arquivado"; botão Excluir |
| RF-PRO-04 Coordenador gerencia colaboradores | ✅ | Diálogo Equipe |
| RF-PRO-05 Coordenador/admin arquivam e desarquivam projetos | ✅ | Bloqueio com publicações em andamento |
| RF-PRO-06 Autocadastro de professores com aprovação | ✅ | Cadastro pendente até aprovação |
| RF-EST-01 Autocadastro de estudantes | ✅ | |
| RF-EST-02 Cadastrar produto em projeto classificado/em andamento, anexos e declaração | ✅ | Agora com tipo de produto e instruções de uso |
| RF-EST-03 Editar/excluir rascunho ou devolvido e reenviar | ✅ | |
| RF-EST-04 Acompanhar estado e parecer | ✅ | Inclui o motivo de arquivamento |
| RF-VIS-01 Consulta pública sem login | ✅ | |
| RF-VIS-02 Busca (título, resumo, conteúdo) e filtros (tipo de projeto, área, projeto, **tipo de produto**) | ✅ | E7; busca também em instruções de uso e nome do tipo |
| RF-VIS-03 Detalhes com projeto e equipe; baixar arquivos | ✅ | |

**Resumo RF: 17 ✅ e 1 ✅\* (18 requisitos), nenhum parcial ou não atendido.**

### Quadro 5 – Requisitos não funcionais
| Requisito | Situação | Evidência / observação |
|---|:-:|---|
| RNF-01 Chrome, Firefox e Edge | 🟡 | Chrome e Firefox 159.0 (Linux e Windows) ✅; **Edge pendente** (testar ou justificar: mesmo motor do Chrome) |
| RNF-02 Responsiva (computador, tablet, smartphone) | ✅* | Funciona em tela estreita; melhorias de layout planejadas pelo autor |
| RNF-03 Controle de acesso por perfil e responsabilidade | ✅ | RBAC + equipe do projeto; CORS restrito (E2). Conferir `BACKEND_CORS_ORIGINS` no `.env` (sem `"*"`) |
| RNF-04 Senhas com bcrypt | ✅ | `bcrypt` direto; `passlib` removido |
| RNF-05 Acessibilidade (WCAG 2.2) | ✅ | E1: semântica na web, contraste testado automaticamente, nomes acessíveis, teclado, zoom 200% e Orca (E8) |
| RNF-06 Validação de entrada e arquivos (tipos, 20 MB, `.env`) | ✅* | Validação pela extensão (limitação registrada) |
| RNF-07 Camadas separadas | ✅ | Flutter / FastAPI (rotas, permissões, schemas) / SQLAlchemy |
| RNF-08 Registro de erros, backup e recuperação | ✅ | E3 |
| RNF-09 Resultado das operações e mensagens compreensíveis | ✅ | Mensagens da API em português; erro interno amigável (E3) |

**Resumo RNF: 5 ✅, 3 ✅\*, 1 🟡 (RNF-01, Edge).**

### Quadro 6 – Regras de negócio
| Regra | Situação | Evidência / observação |
|---|:-:|---|
| RN-01 Produto vinculado a projeto classificado e em andamento; responsável = coordenador | ✅ | |
| RN-02 Avaliação por professor da equipe antes da publicação | ✅* | Autoavaliação permitida (D1) |
| RN-03 Só aprovados são públicos; arquivados deixam de ser exibidos | ✅* | Atendida na interface; URLs de arquivos já obtidas continuam válidas (D4) |
| RN-04 Devolvidos podem ser editados e reenviados | ✅ | |
| RN-05 Estudante altera só rascunho/devolvido; professor/admin em aprovado sem nova avaliação | ✅ | |
| RN-06 Arquivamento com motivo; congelado até desarquivar | ✅ | |
| RN-07 Decisão só da equipe; admin não avalia | ✅ | |
| RN-08 Anexo só com declaração de autorização | ✅ | |
| RN-09 Classificação do projeto (tipo + área CNPq até o último nível); produtos herdam | ✅ | |
| RN-10 Parecer e motivo visíveis só a autor, professores e admin | ✅ | |
| RN-11 Projeto só é arquivado sem produtos em andamento; congelado; aprovados seguem públicos | ✅ | |
| RN-12 Professor pendente até aprovação | ✅ | |
| RN-13 Exclusão definitiva; estudante só em rascunho/devolvido | ✅ | |
| **RN-14 (nova)** Todo produto tem um tipo de produto (Quadro 2) e herda tipo e área do projeto | ✅ | E7; publicações antigas "pendentes" até a edição |

**Resumo RN: 12 ✅, 2 ✅\* (14 regras).**

---

## 5. Linha para o Quadro 3 do TCC (seção 4.2)

Numerar conforme a sequência já usada no Quadro 3 (este é o incremento seguinte ao da equipe do projeto e arquivamento, de 09/11/2026).

| Incremento | Data | Principais entregas | Testes automatizados |
|---|---|---|---|
| *N* — Alinhamento ao texto e qualidade | 16–17/11/2026 | Testes automatizados do frontend (unidade e widget); acessibilidade do Flutter Web e contraste WCAG 2.2; CORS restrito e dependências completas; registro de erros e guia de cópia de segurança; recuperação de senha (modo de desenvolvimento); instruções de uso; tipo de produto (FORPROEX) com filtro no catálogo; teste em navegadores (Chrome e Firefox). | **270** (162 backend + 108 frontend) |

---

## 6. Para manter o texto do TCC coeso com o sistema

1. **Quadros 4, 5 e 6:** usar a versão revisada de `Alinhamento_TCC_software.md` e **acrescentar a RN-14**.
2. **RF-GER-01:** acrescentar a nota do modo de desenvolvimento (D2).
3. **Limitações / considerações finais:** autoavaliação (D1); arquivos por endereço aleatório (D4); recuperação sem e-mail (D2);
   validação de arquivos pela extensão; Edge não testado (se não for testado até a entrega).
4. **Trabalhos futuros:** envio de e-mail na recuperação; download por rota com controle de acesso; testes de integração e
   execução automática (GitHub Actions); Argon2 no lugar do bcrypt.
5. **3.3 e Quadro 2:** conferir os 20 tipos do FORPROEX (Quadro 9, 2007) + "Material didático"; o tipo é atributo do produto e filtro do catálogo.
6. **Modelo de dados / Figura 2:** a entidade Publicação ganha **tipo de produto** e **instruções de uso**; a API ganha a rota
   de tipos de produto e o registro de erros. Atualizar a Figura 2 se ela mostrar os módulos ou a tabela de publicações.
7. **Metodologia de testes (4.x):** três níveis — `pytest` no backend (162), testes de unidade e de widget no Flutter (108)
   e roteiros manuais (navegadores, acessibilidade).
8. **RNF-01:** usar a redação sugerida em `docs/Teste_navegadores.md`.
9. Itens que continuam valendo dos checkpoints anteriores: Flutter no lugar de React; classificação CNPq; confidencialidade
   do parecer; exceção da RN-05; RN-08 por declaração; RNF-06 com tipos e 20 MB.

---

## 7. Pendências que permanecem

| Prioridade | Item |
|:-:|---|
| 🟠 | **Edge** (RNF-01): testar com o roteiro ou registrar a justificativa. |
| 🟠 | **Tela estreita** (RNF-02): melhorias de layout planejadas pelo autor. |
| 🟠 | Conferir no `backend/.env` que `BACKEND_CORS_ORIGINS` não é `["*"]` (E2). |
| 🟡 | Apagar `frontend/test/widget_test.dart` (`git rm`): ainda existe e faz `flutter test` sem caminho falhar. |
| 🟡 | Confirmar os 108 testes do frontend com `flutter test test/unit test/widget`. |
| 🟡 | Definir o tipo de produto das publicações antigas (são pedidos na próxima edição de cada uma). |
| 🟡 | Futuro: T4 (GitHub Actions), T5 (integração), download com permissão (D4), e-mail na recuperação (D2-a2). |
