# Checkpoint do desenvolvimento — Dobras do Saber

**Data:** 09/11/2026 (fim da tarde) · **Responsável:** Lucas Cantanhede Guerra
**Checkpoint anterior:** `Checkpoint_2026-11-09_edicao.md` (edição de publicações e anexos, Fases A–C)
**Situação:** Etapas 1 a 4 concluídas e testadas pelo autor na interface — filtro por projeto, equipe do
projeto (coordenador e colaboradores), arquivamento de projeto e de publicação, botão Excluir.
Backend com **129 testes automatizados passando**.

---

## 1. O que foi feito nesta etapa

Cada etapa seguiu o mesmo ritual: plano debatido → lista exata de arquivos → autorização → commit do autor
antes e depois → backup do banco nas etapas que mexem no esquema. Nenhum pacote novo foi necessário.

| Etapa | Entrega | Resultado |
|------|---------|-----------|
| **1** | Filtro por projeto no catálogo | Seção **PROJETO** na barra lateral (com contagem e busca quando há mais de 8), aviso "Projeto: X ✕" acima dos cards (visível também no celular), contador "3 de 10 produtos", busca também pelo nome do projeto. No detalhe aberto pelo catálogo, o nome do projeto leva ao catálogo filtrado. Só frontend. |
| **2a** | Equipe do projeto — backend | Tabela nova `projeto_professores`. Quem cria o projeto vira **Coordenador**; o admin precisa indicar o coordenador. Coordenador e admin gerenciam **Professores colaboradores**; só o admin troca o coordenador (o anterior sai da equipe). Só a equipe edita o projeto, avalia e edita as publicações dele; fila de revisão por professor. Regra de transição para projetos antigos sem coordenador. Rotas: colaboradores, coordenador, `GET /usuarios/professores`, filtros `meus` e `sem_coordenador`. |
| **2b** | Equipe do projeto — telas | Card do projeto com coordenador e colaboradores, etiqueta "Sem coordenador", filtros "Meus projetos" e "Sem coordenador". Diálogo **Equipe** (adicionar/remover, Definir/Trocar coordenador). Admin escolhe o coordenador ao criar. Editar/Equipe só para coordenador e admin; Aprovar/Devolver/Editar da publicação só para a equipe. O app passou a guardar o id do usuário (vem no token). |
| **2c** | Fila de revisão por equipe | O item "Fila de revisão" do professor passou a usar `GET /publicacoes/pendentes` (antes usava a lista geral e mostrava projetos de outros). Busca local na fila. |
| **3** | Arquivar projeto | Coordenador e admin arquivam/desarquivam. Bloqueado com publicações em andamento (a mensagem lista quais). Projeto arquivado fica **congelado** (projeto, equipe e publicações); não recebe publicações novas; as aprovadas **continuam no catálogo**. O arquivamento é guardado à parte (`arquivado_em`): ao desarquivar, o projeto volta ao status que tinha. |
| **4** | Arquivar publicação e Excluir | Estado novo **"arquivado"**, só para aprovadas (RN-06): sai do catálogo, **motivo obrigatório** (visível ao autor, professores e admin), publicação congelada, Desarquivar devolve a "aprovado". Botão **Excluir** com confirmação (descartar = excluir, sem registro). Filtro "Arquivado" nas listas. Contagem de arquivadas no dashboard (API). |

### Decisões tomadas com o autor nesta etapa
1. **Nome do papel:** *Coordenador* (responsável pelo projeto) e *Professor colaborador*.
2. **Avaliação:** só os professores da equipe do projeto; o admin consulta tudo, mas não avalia (RN-07 mantida).
3. **Edição do projeto:** coordenador e admin; o colaborador avalia, mas não altera o projeto.
4. **O colaborador não sai sozinho:** coordenador ou admin removem.
5. **Troca de coordenador:** só o admin; o coordenador anterior sai da equipe.
6. **Transição:** projeto antigo sem coordenador aceita avaliação de qualquer professor até o admin definir.
7. **Professor só edita publicações dos projetos da sua equipe.**
8. **Arquivar projeto:** bloqueado com publicações em andamento; projeto e publicações ficam congelados
   (nem o admin altera); as aprovadas continuam públicas; ao desarquivar volta ao status anterior.
9. **"Arquivado" (publicação) serve só para tirar aprovadas do catálogo**, com motivo obrigatório,
   congelada até desarquivar.
10. **Descartar = excluir**, sem registro. O aluno exclui só em rascunho ou em correção (não as enviadas,
    aprovadas ou arquivadas); professor da equipe e admin excluem qualquer uma, exceto arquivadas.
11. **O botão se chama "Excluir".**

---

## 2. Métricas

| Métrica | 21/10 (início) | 22/10 | 09/11 manhã | 09/11 tarde (edição) | **09/11 (agora)** |
|---------|---------------:|------:|------------:|---------------------:|------------------:|
| Arquivos Dart (`frontend/lib`) | 25 | 32 | 35 | 35 | **36** |
| Linhas de código Dart (sem linhas em branco) | 2.757 | 5.328 | 6.237 | 6.692 | **7.730** |
| Arquivos Python (`app/` + `scripts/`) | 23 | 28 | 32 | 33 | **34** |
| Linhas de código Python (`app/` + `scripts/` + `main.py`) | 980 | 1.483 | 1.920 | 1.928 | **2.377** |
| Rotas da API | 28 | 36 | 39 | 39 | **47** |
| Testes automatizados do backend | 6 | 51 | 78 | 89 | **129** |
| Linhas de teste | 141 | 470 | 778 | 1.062 | **1.717** |
| Tabelas novas / colunas novas no banco (nesta etapa) | — | — | — | — | **1 / 3** |

Banco nesta etapa: tabela `projeto_professores`; colunas `projetos.arquivado_em`,
`publicacoes.motivo_arquivamento` e `publicacoes.arquivado_em` — todas criadas ao iniciar o backend, sem apagar dados.

### Cobertura dos requisitos do TCC

Legenda: ✅ atendido · 🟡 parcial · ❌ não iniciado · ⬆ mudou desde o checkpoint anterior

| Requisito | Situação | Observação |
|-----------|:-------:|------------|
| RF-ADM-01 Gerenciar usuários | ✅ | |
| RF-ADM-02 Perfis, categorias e parâmetros | 🟡 | "Parâmetros" sem tela (limite e tipos de upload no `.env`) |
| RF-ADM-03 Consultar projetos, produtos e estados | ✅ | Agora também equipe, arquivados e "sem coordenador" |
| RF-GER-01 Login, logout e recuperação | 🟡 | Recuperação de senha só no backend, sem tela |
| RF-PRO-01 Professor cadastra/edita projetos | ✅ ⬆ | Com coordenador e colaboradores |
| RF-PRO-02 Aprovar, reprovar, solicitar ajustes | ✅ ⬆ | "Reprovar" = **excluir** (decisão do autor) |
| RF-PRO-03 Editar ou arquivar publicações | ✅ ⬆ | Arquivar aprovadas com motivo; também arquivar projeto |
| RF-EST-01 Cadastro de estudantes | ✅ | |
| RF-EST-02 Produto vinculado a projeto e professor | ✅ ⬆ | O projeto tem coordenador (professor responsável) |
| RF-EST-03 Editar rascunho/devolvida | ✅ | Agora também **Excluir** |
| RF-EST-04 Acompanhar estado das submissões | ✅ | Inclui o estado "Arquivado" com o motivo |
| RF-VIS-01 Consulta pública sem login | ✅ | |
| RF-VIS-02 Busca e filtros (categoria, projeto, tipo) | ✅ ⬆ | Filtro por projeto no catálogo |
| RF-VIS-03 Detalhes, links e download | ✅ | Detalhe mostra coordenador e colaboradores |
| RN-01 Produto vinculado a projeto e responsável | ✅ ⬆ | Projeto obrigatório + coordenador |
| RN-02 Avaliação antes de publicar | ✅ | |
| RN-03 Só aprovados são públicos | ✅ | Arquivadas também ficam fora |
| RN-04 Devolvidos podem ser editados e reenviados | ✅ | |
| RN-05 Alteração relevante exige nova avaliação | 🟡 | Exceção do autor: aprovada com arquivo trocado por professor/admin não volta para avaliação |
| RN-06 Arquivados saem da consulta pública | ✅ ⬆ | Estado "arquivado" com motivo |
| RN-07 Decisão acadêmica é do professor | ✅ ⬆ | Agora restrita aos professores da equipe do projeto |
| RN-08 Arquivos só com autorização de divulgação | ✅ | Declaração no formulário |

**Resumo:** RF — **12 ✅, 2 🟡, 0 ❌** (antes 9/5/0) · RN — **7 ✅, 1 🟡, 0 ❌** (antes 5/2/1).
Todos os requisitos ❌ foram eliminados.

**Para manter o texto do TCC coeso com o sistema** (sem reescrever agora):
- RN-01 / RF-EST-02: o "professor responsável" é o **Coordenador do projeto**, que pode ter **Professores colaboradores**.
- RN-07: a decisão acadêmica é dos **professores da equipe do projeto**; o administrador consulta, mas não avalia.
- RF-PRO-02: **"reprovar" é implementado como excluir** (descartar sem registro); "solicitar ajustes" = devolver.
- RF-PRO-03 / RN-06: publicação **arquivada** sai da consulta pública, com motivo obrigatório; projeto
  arquivado fica congelado, mas suas publicações aprovadas continuam públicas.
- Requisito novo a registrar: **equipe do projeto** (coordenador + colaboradores) e **arquivamento de projeto**.
- Continuam valendo os itens anteriores: Flutter no lugar de React, classificação CNPq, confidencialidade
  do parecer, exceção da RN-05, RN-08 por declaração, RNF-06 com tipos e 20 MB.

---

## 3. Riscos e pendências técnicas

| Prioridade | Item | Situação |
|:---------:|------|---------|
| 🟠 Média | Projetos antigos **sem coordenador** | A regra de transição deixa qualquer professor avaliar. Definir o coordenador de todos pelo filtro "Sem coordenador" encerra a transição. |
| 🟠 Média | `frontend/test/widget_test.dart` é o teste padrão do contador | `flutter test` falha. |
| 🟠 Média | Telas do Flutter sem testes automatizados | Validação do front é manual (roteiros dos checkpoints). |
| 🟡 Baixa | Reverter o código da Etapa 4 com publicações arquivadas | O código antigo não conhece o estado "arquivado": desarquivar antes. |
| 🟡 Baixa | Dashboard (tela) não mostra a contagem de arquivadas | A API já devolve `publicacoes_por_status.arquivado`. |
| 🟡 Baixa | Exclusão definitiva sem registro | Decisão do autor; não há como recuperar uma publicação excluída (backup do banco é a única via). |
| 🟡 Baixa | Declaração da RN-08 e alterações em aprovadas não ficam registradas | Possível histórico/auditoria futura. |
| 🟡 Baixa | Contagens da barra lateral do catálogo usam até 50 publicações carregadas | Mover para a API quando o acervo crescer. |

---

## 4. Roteiro de testes manuais desta etapa

Pré-requisitos: `pytest -q` → **129 passed**; uvicorn **dentro de `backend/`** com o venv ativo
(reiniciar para criar a tabela e as colunas novas); `flutter run -d chrome`.

### 4.1 Catálogo (Etapa 1)
- [x] Filtro PROJETO, aviso "Projeto: X ✕", contador "N de M", link do projeto no detalhe.

### 4.2 Equipe do projeto (Etapas 2a–2c)
- [x] Admin define coordenador de projeto antigo; cria projeto escolhendo o coordenador.
- [x] Coordenador adiciona/remove colaborador; colaborador não vê Editar/Equipe, mas avalia.
- [x] Professor de fora não vê Aprovar/Devolver/Editar nem as publicações do projeto na Fila.
- [x] Admin troca o coordenador; o anterior sai da equipe.

### 4.3 Arquivar projeto (Etapa 3)
- [x] Bloqueio com publicações em andamento (lista quais); arquivar com só aprovadas.
- [x] Publicações aprovadas continuam no catálogo, congeladas; projeto some de "Nova publicação".
- [x] Desarquivar volta ao status anterior.

### 4.4 Arquivar publicação e Excluir (Etapa 4)
- [x] Motivo obrigatório; some do catálogo; autor vê em "Arquivado" com o motivo; Desarquivar devolve.
- [x] Excluir com confirmação: aluno só em rascunho/em correção; professor da equipe e admin nas demais (exceto arquivadas).

---

## 5. Próximos passos sugeridos
1. **Encerrar a transição:** definir o coordenador de todos os projetos antigos (filtro "Sem coordenador").
2. **Tela de recuperação de senha** (RF-GER-01) — o backend já tem a rota. Fecha um 🟡.
3. **"Parâmetros" do admin** (RF-ADM-02): decidir se é necessário (ex.: limite e tipos de upload pela tela) ou
   se o texto do TCC deve ser ajustado. Fecha o outro 🟡.
4. **Qualidade:** corrigir `widget_test.dart`; mostrar "Arquivadas" no dashboard; avaliar registro (auditoria)
   da declaração da RN-08 e das alterações em publicações aprovadas.
5. **Atualizar o texto do TCC** com os itens da seção 2 (coerência entre documento e sistema).
