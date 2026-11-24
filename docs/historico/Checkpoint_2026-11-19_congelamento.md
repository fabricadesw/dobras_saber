# Checkpoint do desenvolvimento — Dobras do Saber (rodada final e congelamento)

**Data:** 19/11/2026 · **Atualizado em:** 22/11/2026 (R9 a R13) · **Responsável:** Lucas Cantanhede Guerra
**Checkpoint anterior:** `Checkpoint_2026-11-17_design.md` (avaliação heurística e padrão visual)
**Situação:** rodada final antes do congelamento concluída (etapas R1–R5 e R8): responsividade (grupo B da avaliação
heurística, RNF-02), e-mail do autor fora da API para visitantes (LGPD), registro do aceite da declaração de autorização
(RN-08) e limpeza das dependências. Em 20–21/11, a **avaliação informal de um colega de curso** (João) levou à rodada
**R9** — defeitos da busca do catálogo e melhorias de filtro (seção 6-A). Em 22/11, a R11 trocou o ícone do botão
"Painel" e removeu um aviso do analisador, e a **R13** tornou fixos os tipos de projeto (Ensino, Pesquisa, Extensão,
Indissociável), por decisão do autor que reabriu o congelamento.

> **Versão final do software descrita no TCC: tag `v1.0.2-tcc` (22/11/2026).** O sistema está **congelado** a partir
> dela. As tags `v1.0-tcc` e `v1.0.1-tcc` permanecem como marcos intermediários.

Testes: **174 no backend** e **194 no frontend** — **368** no total, todos passando (confirmados pelo autor em 22/11).

---

## 1. Entregas da rodada
| Etapa | Entrega | Problemas / requisito |
|---|---|---|
| **R1** | Larguras padrão em um só arquivo (`app_layout.dart`: celular < 600, tablet 600–1024, computador ≥ 1024); catálogo com botão **"Filtros (n)"** que abre os filtros num painel inferior, com chips removíveis; cabeçalho do catálogo em duas linhas no celular | P01 (sev. 3), P13, P17 · RNF-02 |
| **R2** | Projetos: ações num menu **"⋮"** no celular; painel, dashboard e usuários usando as larguras padrão; card do catálogo **sem o tom acinzentado** ao passar o mouse | P09, P17 · RNF-02 |
| **R3** | **Todas as telas verificadas a 360 px** (14 testes automáticos que falham se algo estourar a largura) e correções: cadastro, detalhe (abas com rótulos curtos e ícone de abrir/baixar), listas, painel, dashboard, usuários e projetos | RNF-02 |
| **R4** | **E-mail do autor fora da API para visitantes**: no catálogo nunca vai; no detalhe só para quem está logado; `psycopg2-binary` retirado do `requirements.txt` (fica só o `psycopg` 3, o driver usado) | LGPD (minimização) · RNF-04 |
| **R5** | **RN-08 registrada**: o envio de arquivo exige o aceite da declaração também na API (`400` sem ele) e grava a data e a hora (`produtos.autorizacao_divulgacao_em`); a aba Arquivos mostra "Autorização de divulgação aceita em dd/mm/aaaa" para usuários logados; arquivos antigos ficam "aceite não registrado" | RN-08 |
| **R8** | **Identidade na aba e tela de carregamento**: título "Dobras do Saber" (antes "frontend"), ícone da aba com o hexágono do logo, ícones do app instalado e manifesto com nome e cores do sistema; enquanto o Flutter carrega aparece uma tela verde com o logo e "Carregando…" (antes ficava em branco), que some quando o app desenha a primeira tela — sem espera extra e sem porcentagem inventada; respeita "reduzir movimento" | H1 · RNF-05 |
| **R9a** | **Busca do catálogo corrigida**: passa a procurar também no conteúdo e nas instruções de uso (o campo prometia "título, resumo ou conteúdo") e a **ignorar acentos e maiúsculas** ("historia" encontra "História"); função `semAcento()` própria, sem pacote | defeito apontado pelo usuário · RF-VIS-02 · H2 |
| **R9b** | **Barra de pesquisa** limitada a 480 px e centralizada no cabeçalho (o limite existia no código, mas não era aplicado) | defeito apontado pelo usuário · H8 |
| **R9c** | **Filtros ativos e "Ver tudo"**: faixa acima dos cards com cada filtro e a busca como etiqueta removível e "Limpar tudo"; "Ver todos" no contador; tela vazia com "Limpar filtros e ver todos os produtos"; "Limpar" na barra lateral; logo e nome levam ao catálogo completo | H1, H3 |
| **R9d** | **Filtros dependentes (facetados)**: cada seção conta com os outros filtros e a busca aplicados (marcar "Ensino" restringe projetos, tipos de produto e áreas); o item escolhido nunca some | sugestão do usuário · H5, H7 |
| **R9e** | **Um só botão "Nova publicação"** para o estudante (saiu o item repetido do menu; todos os perfis usam o botão da lista) | sugestão do usuário · H4 |
| **R11** | **Ícone próprio para o botão "Painel"** (maleta, "área de trabalho", válida para os três perfis) — antes repetia o ícone do item Dashboard, que o estudante nem tem; remoção de um parâmetro sem uso no menu do painel (aviso do `flutter analyze` deixado pela R9e) | H4 (um ícone por conceito) |
| **R13** | **Tipos de projeto fixos**: `Enum TipoProjeto` (Ensino, Pesquisa, Extensão, Indissociável) em `app/core/tipos_projeto.py`; a tabela `categorias` vira referência, **sincronizada ao iniciar** (cria o que falta, corrige nome e descrição mantendo o id — "Extenção" → "Extensão" — e não apaga categorias fora da lista); removidas as rotas de criar, alterar e excluir categoria (`405`; API de 48 para 45 rotas) e a tela "Categorias" do painel do administrador | decisão do autor · simplificação (lista definida pelo modelo institucional) |

Banco nesta rodada: coluna `produtos.autorizacao_divulgacao_em`, criada ao iniciar o backend, sem perda de dados
(backup com `pg_dump` antes da R5); na R13, só dados — nomes e descrições das categorias alinhados à lista fixa, sem
mudar a estrutura nem os ids.

## 2. Decisões tomadas
| # | Decisão | Motivo |
|---|---|---|
| 1 | RN-08 pela opção **(a)**: gravar a data do aceite a cada arquivo, em vez de só registrar como limitação | Prova do aceite com custo baixo (uma coluna, sem perda de dados) |
| 2 | O aceite fica **no arquivo**, não na publicação | Cada envio é uma declaração; arquivos trocados depois têm o próprio aceite |
| 3 | Arquivos anteriores à regra **continuam visíveis**, sem data | Não apagar nem esconder conteúdo já aprovado |
| 4 | E-mail **sempre** fora do catálogo, mesmo para quem está logado; no detalhe só com login | Minimização (LGPD): a lista não precisa do e-mail |
| 5 | Filtros do catálogo no celular e tablet num **painel inferior** (bottom sheet), sem pacote novo | Padrão conhecido do Material; mesmos filtros do computador (H4, H7) |
| 6 | Três larguras padrão para todo o app | Fim dos pontos de quebra diferentes por tela (P17) |
| 7 | Avisos "info" do `flutter analyze` mantidos (24) | Só sugestões de estilo e `value` → `initialValue`; mudar agora traria risco sem ganho para o usuário |
| 8 | Tela de carregamento **só durante o carregamento real** do Flutter, com barra indeterminada (a do protótipo tinha porcentagem simulada e 2–3 s de espera) | Não atrasar o usuário nem mostrar um progresso falso (H1) |
| 9 | Ícone da aba com **só o hexágono interno** do logo | O anel com texto fica ilegível em 16–32 px |
| 10 | Busca do catálogo **no app, sem acento**, em vez de mudar o backend | A busca do catálogo já é feita sobre as publicações carregadas; sem pacote novo nem mudança no banco |
| 11 | **Filtro facetado**: a seção do filtro escolhido mantém as alternativas; o item escolhido aparece com 0 em vez de sumir | Trocar de opção sem desmarcar antes; sempre há como desfazer (H3) |
| 12 | "Nova publicação" **só no botão da lista**, para todos os perfis | Um caminho só para a mesma ação (H4); o botão fica junto da lista que recebe a publicação nova |
| 13 | Favoritos, "Meus interesses", visualização de arquivos na página, links externos e vínculo estudante–projeto **ficam para trabalhos futuros** | Exigem tabelas, telas ou regras novas — fora do congelamento |
| 14 | Botão "Painel" com o ícone **`work_outline`** (maleta); `dashboard_outlined` só no item Dashboard (verificado por teste) | O painel é a área de trabalho de todos os perfis; o dashboard é uma tela dela (H4) |
| 15 | ~~`v1.0.1-tcc` como versão final~~ → substituída pela `v1.0.2-tcc` (R13) | O autor reabriu o congelamento para tornar fixos os tipos de projeto |
| 16 | Tipos de projeto **fixos por enum + tabela de referência sincronizada** (opção A), e não enum "puro" sem tabela (opção B) | Mesmo resultado para o usuário, sem migrar chaves estrangeiras nem refazer os modelos de dados do TCC; mesmo raciocínio dos tipos de produto (RN-14) |
| 17 | A sincronização **corrige no lugar e não apaga** | Mantém os vínculos de projetos e publicações; categoria estranha vira aviso no log para o administrador decidir |
| 18 | **`v1.0.2-tcc` é a versão final** descrita no TCC | Decisão do autor (22/11) |

## 3. Métricas
| Métrica | 17/11 (alinhamento) | 17/11 (design) | 19/11 (congelamento) | **22/11 (`v1.0.2-tcc`, final)** |
|---|--:|--:|--:|--:|
| Arquivos Dart (`frontend/lib`) | 39 | 41 | 42 | **42** (+ `texto.dart`, − `categorias_screen.dart`) |
| Linhas de código Dart (sem linhas em branco) | 8.311 | 8.845 | 9.271 | **≈ 9.050** (ver nota) |
| Arquivos Python (`app/` + `scripts/`) | 37 | 37 | 37 | **38** (+ `tipos_projeto.py`) |
| Linhas de código Python (`app/` + `scripts/` + `main.py`, sem linhas em branco) | 2.605 | 2.605 | 2.650 | **≈ 2.680** (ver nota) |
| Rotas da API | 48 | 48 | 48 | **45** (− criar, alterar e excluir categoria; + `GET /` de boas-vindas) |
| Testes automatizados do backend | 162 | 162 | 172 | **174** |
| Arquivos de teste do backend | 13 | 13 | 15 | **16** (+ tipos de projeto) |
| Testes automatizados do frontend | 108 | 147 | 173 | **194** |
| Arquivos de teste do frontend | 9 | 13 | 15 | **17** (+ texto, painel do estudante) |
| Avisos do `flutter analyze` (só "info", nenhum erro) | 46 | 42 | 24 | **23** |
| **Total de testes automatizados** | 270 | 309 | 345 | **368** |

Contagem de linhas: `find … -name '*.dart'|'*.py' | grep -cv '^\s*$'` (sem linhas em branco). Linhas totais de teste
em 19/11: backend 2.323, frontend 2.401 (`wc -l`, incluindo linhas em branco). Em 22/11 a contagem Dart foi 9.391 antes da
R11; a R13 removeu a tela de categorias (cerca de 330 linhas) e os métodos de escrita do serviço — por isso os valores
aproximados. Para os números exatos da versão final, rodar na raiz do projeto:
`find frontend/lib -name '*.dart' -exec cat {} + | grep -cv '^\s*$'` e
`find backend/app backend/scripts backend/main.py -name '*.py' -exec cat {} + | grep -cv '^\s*$'`.

## 4. Linha para o Quadro 3 do TCC (seção 4.2)
| Incremento | Data | Principais entregas | Testes automatizados |
|---|---|---|---|
| *N+2* — Responsividade, privacidade e congelamento | 19–21/11/2026 | Adaptação a celular, tablet e computador com três larguras padrão (filtros do catálogo em painel, menus compactos, todas as telas verificadas a 360 px); e-mail do autor fora da API para visitantes (LGPD); registro da data do aceite da declaração de autorização de divulgação (RN-08); título, ícone e tela de carregamento próprios; correções e melhorias da busca e dos filtros do catálogo a partir da avaliação de um usuário; tipos de projeto fixos; versão final `v1.0.2-tcc` | **368** (174 backend + 194 frontend) |

*(Se preferir separar, a R9 pode ser uma linha própria: "N+3 — Ajustes a partir da avaliação com usuário", 20–21/11/2026,
busca sem acentos e no conteúdo, filtros ativos e dependentes, barra de pesquisa, botão único de nova publicação, ícone
próprio do botão "Painel", tipos de projeto fixos, 368 testes.)*

## 5. Situação final da avaliação heurística (19 problemas)
| Grupo | Itens | Situação |
|---|---|---|
| A. Correções rápidas | P03, P04, P08, P11, P14, P16, P18, P19 | ✅ 17/11 |
| C. Proteção do formulário | P02 (sev. 3) | ✅ 17/11 |
| D. Padrão visual | P05, P06, P07, P10, P12 | ✅ 17/11 |
| B. Responsividade (RNF-02) | P01 (sev. 3), P09, P13, P17 | ✅ 19/11 (R1–R3) |
| E. Ajuda | P15 | ⏳ trabalho futuro (ajuda contextual) |

**Resumo:** **18 dos 19 problemas corrigidos**, inclusive os **2 de severidade 3** (P01 e P02). Fica pendente só o
P15 (ajuda contextual), registrado como trabalho futuro.

**Texto sugerido** (troca o último parágrafo do texto do checkpoint de design):
> Foram corrigidos **18 dos 19 problemas**, entre eles os dois de severidade 3 — a perda do conteúdo digitado ao sair do
> formulário e o desaparecimento dos filtros do catálogo em telas estreitas. A adaptação a celulares e tablets foi
> verificada por testes automatizados que desenham todas as telas numa largura de 360 px e falham se algum elemento
> ultrapassar a tela. Permanece como trabalho futuro a ajuda contextual.

## 6. Requisitos que mudaram de situação nesta rodada
| Requisito | Antes | Agora |
|---|---|---|
| **RNF-02** (responsividade) | Parcial (só telas largas) | **Atendido**: três larguras padrão; todas as telas verificadas a 360 px |
| **RN-08** (autorização de divulgação) | Atendida por declaração na tela | **Atendida e registrada**: exigida pela API, com data do aceite gravada por arquivo |
| **LGPD / minimização** | E-mail escondido só na tela | **E-mail fora da API** para visitantes; só o primeiro nome no catálogo e no detalhe |
| **Gestão de categorias (admin)** | Admin criava, renomeava e excluía categorias | **Lista fixa** (Ensino, Pesquisa, Extensão, Indissociável); o admin não gerencia mais categorias (R13) |

**Para o texto do TCC:** na RN-08, acrescentar "o sistema registra a data e a hora do aceite de cada arquivo";
no RNF-02, citar as três larguras (celular < 600 px, tablet 600–1024 px, computador ≥ 1024 px) e a verificação a 360 px;
na seção de privacidade, citar que a API não envia o e-mail do autor a visitantes.

**R13 no texto do TCC:**
- **Requisitos:** retirar do administrador a função "gerenciar categorias"; registrar que os tipos de projeto são uma
  lista fixa definida pelo modelo institucional (Ensino, Pesquisa, Extensão e Indissociável).
- **Quadro 9 (módulos da API):** 45 rotas; o módulo de categorias passa a ser só de consulta (2 rotas).
- **Figuras 4 e 5 (modelos conceitual e lógico):** a entidade/tabela de categoria permanece; acrescentar a observação
  "tabela de referência com valores fixos". Na Figura 5, incluir também `produtos.autorizacao_divulgacao_em` (R5).
- **Telas (6.5):** o painel do administrador não tem mais "Categorias".

## 6-A. Avaliação informal com usuário (R9)
Um colega de curso (João) usou versões iniciais do sistema e anotou observações livres. Cada uma foi conferida no
código atual e classificada:

| Observação do usuário | Situação no código | Encaminhamento |
|---|---|---|
| "Sem tela de editar" | Existia desde 09/11 (versão testada era anterior) | ✅ já resolvido |
| Ao escolher o tipo (ex.: Extensão), os projetos deveriam se restringir | No formulário já funcionava; no catálogo, não | ✅ R9d (filtros dependentes) |
| Escolher o projeto entre muitos é maçante | Formulário já tinha busca e filtros por tipo e área | ✅ atendido; busca no servidor como trabalho futuro |
| Barra de pesquisa menor | Limite de 480 px não era aplicado (defeito) | ✅ R9b |
| "Questões de busca" | Catálogo não buscava no conteúdo e diferenciava acentos (defeito) | ✅ R9a |
| Dois botões de "Nova publicação" | Menu do estudante + botão da lista | ✅ R9e |
| Aba "Meus projetos" | Professor já tinha o filtro "Meus projetos"; estudante não tem vínculo com projeto (RN-01) | ✅ professor · ⏳ estudante: trabalho futuro |
| Categorias predefinidas | Mantidas pelo admin (permitiu incluir "Indissociável") | decisão mantida |
| Ver arquivos na própria página; links externos | Arquivos abrem em nova aba; links fora do escopo | ⏳ trabalho futuro |
| Favoritos; "Meus interesses" | Não existem | ⏳ trabalho futuro |

Na mesma rodada, ao planejar a R9d, o autor apontou o risco de o usuário "se perder" nos filtros sem saber voltar ao
catálogo completo — daí a R9c (filtros ativos e "Limpar tudo"), feita antes dos filtros dependentes.

**Texto sugerido** (seção de avaliação, após a avaliação heurística):
> Complementarmente, um estudante do curso utilizou versões iniciais do sistema e registrou observações livres sobre o
> uso. Cada observação foi confrontada com a versão vigente: parte já havia sido resolvida em incrementos anteriores;
> duas revelaram defeitos na busca do catálogo — que não considerava o conteúdo das publicações e diferenciava palavras
> com e sem acento — e na largura da barra de pesquisa, ambos corrigidos; outras motivaram melhorias de uso, como a
> restrição das opções de filtro conforme as escolhas já feitas, a exibição dos filtros ativos com opção de limpá-los e
> a unificação do botão de nova publicação. Sugestões que exigiriam novas funcionalidades (favoritos, áreas de interesse,
> visualização de arquivos na própria página) foram registradas como trabalhos futuros. Por envolver um único
> participante, sem roteiro de tarefas, essa avaliação tem caráter exploratório.

## 7. Telas a capturar para as seções 6.4 e 6.5
Capturar **depois** de corrigir os dados pelo painel (item 1 da seção 9), com publicações reais e aprovadas.

**Como capturar no Chrome:**
- **Computador:** janela em **1366 × 768** (ou tela cheia em 1366 px) e zoom 100%.
- **Celular:** F12 → **Ctrl+Shift+M** (modo dispositivo) → escolher um aparelho de **390 × 844** (ex.: iPhone 12 Pro) ou
  digitar 390 × 844 → menu "⋮" da barra de dispositivos → **Capture screenshot**.
- Use **Capture full size screenshot** para telas mais longas que a janela (ex.: formulário).

| # | Tela | Perfil | O que deve aparecer | Computador | Celular |
|:-:|---|---|---|:-:|:-:|
| 1 | **Catálogo** | Visitante | Busca, filtros (computador: barra; celular: botão "Filtros (n)"), cards com faixa por tipo de projeto | ☐ | ☐ |
| 1b | Catálogo — filtros abertos | Visitante | Painel inferior com os filtros e um filtro aplicado | — | ☐ |
| 1c | Catálogo — filtrado | Visitante | Um tipo de projeto marcado e uma busca: faixa "filtros ativos" com "Limpar tudo" e listas laterais restritas (R9c/R9d) | ☐ | — |
| 2 | **Detalhe da publicação** | Visitante | Cabeçalho, selos (tipo de projeto, tipo de produto), abas, primeiro nome do autor **sem e-mail** | ☐ | ☐ |
| 2b | Detalhe — aba Arquivos | Logado | Arquivo com "Autorização de divulgação aceita em …" | ☐ | ☐ |
| 3 | **Formulário em blocos** | Estudante | Os 4 blocos numerados, área tracejada de envio e a declaração da RN-08 marcada | ☐ | ☐ |
| 4 | **Fila de revisão** | Professor da equipe | Publicações "Submetido" do projeto; no detalhe, Aprovar e Devolver | ☐ | ☐ |
| 5 | **Painel (dashboard)** | Administrador | Cartões de totais e publicações por situação; no celular, menu lateral aberto | ☐ | ☐ |
| 6 | **Projetos e equipe** | Coordenador ou admin | Lista com tipo e área CNPq; no celular, o menu "⋮"; tela da equipe (coordenador e colaboradores) | ☐ | ☐ |

Sugestão de figuras: seção 6.4 com as telas públicas e do estudante (1, 2, 3); seção 6.5 com as do professor e do
administrador (4, 5, 6). Para economizar espaço, juntar computador e celular da mesma tela numa figura só
(celular ao lado). Fonte das figuras: "Elaborado pelo autor (2026)".

## 8. Versão do TCC (tags Git)
| Tag | Commit | Data | Papel |
|---|---|---|---|
| `v1.0-tcc` | `bd700de2` (R10) | 22/11/2026 | Marco do congelamento (R1–R10) |
| `v1.0.1-tcc` | R11–R12 (se criada) | 22/11/2026 | Marco intermediário (ícone do botão "Painel") |
| **`v1.0.2-tcc`** | commit do checkpoint da R13 | 22/11/2026 | **Versão final descrita no TCC** |

Fechamento da versão final (o checkpoint entra **dentro** da tag):
```bash
cd ~/Documentos/projeto_dobras/dobras-do-saber
git add backend/app backend/main.py backend/tests
git add frontend/lib/services/categoria_service.dart frontend/lib/views/painel/painel_screen.dart frontend/test/widget/telas_estreitas_test.dart
git add docs/Permissoes_API.md docs/Checkpoint_2026-11-19_congelamento.md
git status            # categorias_screen.dart como "deleted"; nenhum PDF de backend/uploads
git commit -m "feat(R13): tipos de projeto fixos (enum + tabela sincronizada); remove CRUD de categorias"
git push origin master
git tag -a v1.0.2-tcc -m "Versão final do software descrita no TCC (22/11/2026)"
git push origin v1.0.2-tcc
git ls-remote --tags origin
```
**No texto do TCC (seção 6.8):** citar o repositório `github.com/MacuxiDev/Dobras-do-saber` e a tag `v1.0.2-tcc`.
Nenhuma alteração de código depois dela; se algo indispensável aparecer até a defesa, corrigir e marcar `v1.0.3-tcc`,
registrando no texto.

## 9. Pendências (do autor, sem código)
| Prioridade | Item |
|:-:|---|
| ✅ | Categoria "Extenção" → "Extensão": corrigida automaticamente pela sincronização da R13 (22/11). |
| 🟠 | **Demais dados pelo painel:** "Historia da Mátematica" → "História da Matemática"; publicação 14 ("aplição", "extenção", "githu"); projeto Gaia ("Apresentção", "musica"); publicações de teste ("asdfasdfasdf" etc.). Antes das capturas. |
| ✅ | **Tipo de produto** das publicações antigas: todas as 11 aprovadas aparecem com tipo no catálogo (20/11). Conferir com `SELECT … WHERE tipo_produto IS NULL` → 0 linhas. |
| 🟠 | **`backend/.env`:** trocar `BACKEND_CORS_ORIGINS=["*"]` pelas duas linhas do `.env.example` (origens + regex de `localhost`) e reiniciar o backend. |
| 🟡 | **Microsoft Edge** (RNF-01): itens 1 e 4 verificados (20/11); demais não percorridos e versão a anotar — ver `Teste_navegadores.md`. |
| ✅ | Checklist manual da R5: arquivo novo com "aceita em 20/11/2026" e arquivo antigo sem a linha (20/11). Falta só conferir sem login. |
| ✅ | Responsividade verificada pelo autor redimensionando o navegador (21/11) — `Teste_navegadores.md`, seção 4. |
| ✅ | Testes da versão final: **174 no backend e 194 no frontend** (22/11); `flutter analyze` com 23 avisos "info", nenhum erro ou warning. |
| ✅ | Recuperação de senha testada de ponta a ponta (código no terminal do backend, troca de senha e login) — 22/11. |
| 🟡 | Commit da R13 e tag `v1.0.2-tcc` (seção 8). |
| 🟡 | Capturas da seção 7 e redação das seções 6.4, 6.5, 6.7 e 6.8. |

## 10. Fora do escopo (trabalhos futuros)
- Ajuda contextual (grupo E da avaliação heurística, P15).
- Envio de e-mail na recuperação de senha (hoje em modo de desenvolvimento).
- Download por rota com controle de acesso (D4; hoje os arquivos são servidos por endereço aleatório).
- Ferramenta de migração de banco (ex.: Alembic) no lugar das migrações idempotentes na inicialização.
- Histórico de avaliações (hoje fica só o último parecer).
- Execução automática dos testes (GitHub Actions) e testes de integração.
- **Arquivos enviados pelos usuários fora do repositório:** hoje `backend/uploads/` não está no `.gitignore`, e anexos
  de teste provavelmente já foram enviados ao GitHub (conferir com `git ls-files backend/uploads`). Antes de qualquer publicação real, incluir `uploads/` no `.gitignore`, retirar os
  arquivos do Git (`git rm --cached`) e, se houver dados pessoais, limpar o histórico — registrar como limitação no TCC.
- Sugestões da avaliação com usuário (seção 6-A): favoritos, "Meus interesses", visualização de arquivos na própria
  página, links externos, vínculo do estudante a projetos ("Meus projetos" do estudante) e busca de projetos no servidor
  para catálogos muito grandes.
