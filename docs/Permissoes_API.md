# Perfis e permissões da API — Dobras do Saber

## Perfis

Definidos em `backend/app/core/perfis.py` (Enum `Perfil`):

| Perfil          | Valor na API      | Nomes antigos aceitos e convertidos automaticamente |
|-----------------|-------------------|-----------------------------------------------------|
| Administrador   | `administrador`   | `admin`, `adm`                                      |
| Professor       | `professor`       | `professor coordenador`, `coordenador`, `docente`   |
| Estudante       | `estudante`       | `bolsista`, `aluno`                                 |

- A coluna no banco continua texto: **não precisa migrar o schema**.
- Perfis antigos já gravados funcionam mesmo sem migrar, mas o recomendado é padronizar uma vez:
  `python -m scripts.migrar_perfis` (simula) → `python -m scripts.migrar_perfis --aplicar` (grava).
- Valor desconhecido no banco é tratado como `estudante` (menor privilégio).

## Cadastro de usuários

- **Estudante** se cadastra pela tela de cadastro e já pode entrar.
- **Professor** se cadastra pela tela de cadastro, mas a conta fica com status `pendente`
  e o login responde *"Cadastro aguardando aprovação da administração."* até o admin aprovar.
- **Administrador** nunca se cadastra sozinho: é criado por outro admin ("Novo usuário")
  ou pelo script `python -m scripts.criar_admin`.
- Status possíveis: `ativo`, `inativo` (desativado pelo admin), `pendente`.
- Regra de e-mail institucional: **ainda não implementada** (decisão adiada).

## Matriz de permissões

| Recurso / ação                               | Visitante | Estudante                          | Professor | Admin |
|----------------------------------------------|:---------:|:----------------------------------:|:---------:|:-----:|
| Cadastrar-se (`POST /usuarios/`)             | ✔ estudante (ativo) ou professor (**pendente**) | — | — | ✔ qualquer perfil, já ativo |
| Ver/alterar o próprio nome e senha (`/usuarios/me`) | — | ✔                                  | ✔         | ✔     |
| Listar, ver, alterar, desativar, reativar usuários | ✘   | ✘                                  | ✘         | ✔     |
| Aprovar / recusar cadastro pendente          | ✘         | ✘                                  | ✘         | ✔     |
| Criar / alterar / excluir categoria          | ✘         | ✘                                  | ✘         | ✘ (lista fixa — R13) |
| Criar projeto (quem cria vira coordenador)   | ✘         | ✘                                  | ✔         | ✔ (indica o coordenador) |
| Alterar projeto                              | ✘         | ✘                                  | só o coordenador | ✔ |
| Adicionar / remover colaborador              | ✘         | ✘                                  | só o coordenador | ✔ |
| Trocar o coordenador                         | ✘         | ✘                                  | ✘         | ✔     |
| Listar professores (`GET /usuarios/professores`) | ✘     | ✘                                  | ✔         | ✔     |
| Excluir projeto                              | ✘         | ✘                                  | ✘         | ✔     |
| Arquivar / desarquivar projeto               | ✘         | ✘                                  | só o coordenador | ✔ |
| Listar publicações aprovadas (`GET /publicacoes/`) | ✔   | ✔                                  | ✔         | ✔     |
| Minhas publicações (`GET /publicacoes/minhas`) | ✘       | ✔                                  | ✔         | ✔     |
| Todas as publicações (`GET /publicacoes/gestao`) | ✘     | ✘                                  | ✔         | ✔     |
| Fila de revisão (`GET /publicacoes/pendentes`) | ✘       | ✘                                  | só dos projetos da sua equipe | ✔ todas (só consulta) |
| Ver detalhe de publicação não aprovada       | ✘         | só as próprias                     | ✔         | ✔     |
| Criar publicação                             | ✘         | ✔                                  | ✔         | ✔     |
| Alterar publicação / anexar ou remover arquivo | ✘       | próprias, em `rascunho` ou `em_correcao` | dos projetos da sua equipe | ✔ qualquer |
| Excluir publicação                           | ✘         | próprias, em `rascunho` ou `em_correcao` | dos projetos da sua equipe | ✔ qualquer |
| Submeter para avaliação                      | ✘         | próprias                           | próprias  | próprias |
| Aprovar / devolver (`POST /{id}/avaliar`)    | ✘         | ✘                                  | só da equipe do projeto | ✘ (RN-07) |
| Arquivar / desarquivar publicação aprovada   | ✘         | ✘                                  | só da equipe do projeto | ✔ |
| Ver o **motivo do arquivamento**             | ✘         | só nas próprias publicações        | ✔         | ✔     |
| Ver o **parecer do professor**               | ✘         | só nas próprias publicações        | ✔         | ✔     |
| Dashboard (`GET /dashboard/estatisticas`)    | ✘         | ✘                                  | ✔         | ✔     |

O parecer é retirado da resposta (`parecer_professor` e `avaliador_id` = `null`) no catálogo público
e no detalhe para quem não é autor, professor ou admin; no banco ele continua salvo.

**E-mail do autor (LGPD: minimização, 19/11/2026):** em `GET /publicacoes/` o autor sai **sempre sem e-mail**
(`autor.email = null`, para todos); em `GET /publicacoes/{id}` o e-mail só é enviado a quem está **autenticado**.
As rotas que exigem login (`/minhas`, `/gestao`, `/pendentes`) mantêm o e-mail. No app, o detalhe mostra só o
primeiro nome do autor e o e-mail apenas para usuários logados.

Respostas: `401` sem login, `403` sem permissão, `404` quando a publicação existe mas o
usuário não pode vê-la (não revela que ela existe), `409` ao excluir projeto em uso, `405` nas rotas de escrita de
categorias (removidas na R13).

## Rotas novas ou alteradas

| Método e rota                         | Observação |
|---------------------------------------|------------|
| `GET /publicacoes/`                   | **Só aprovadas.** Filtros: `busca`, `categoria_id`, `projeto_id`, `skip`/`pagina`, `limite`. O parâmetro `status` é ignorado. |
| `GET /publicacoes/minhas`             | Novo. Publicações do usuário logado. Filtros: `status`, `busca`. |
| `GET /publicacoes/gestao`             | Novo. Admin e professor. Filtros: `status`, `categoria_id`, `projeto_id`, `autor_id`, `busca`. |
| `POST /publicacoes/{id}/avaliar`      | Agora **só professor**. `{"acao": "aprovar"}` ou `{"acao": "devolver", "parecer": "..."}` (parecer obrigatório ao devolver). |
| `GET /usuarios/`                      | Só admin. Filtros: `perfil`, `status`, `busca`. |
| `PUT /usuarios/me`                    | Novo. Altera o próprio `nome` e `senha`. |
| `POST /usuarios/{id}/reativar`        | Novo. Só admin. |
| `POST /usuarios/{id}/aprovar`         | Novo. Só admin. Ativa um cadastro `pendente`. |
| `DELETE /usuarios/{id}/recusar`       | Novo. Só admin. **Apaga** um cadastro `pendente` (contas em uso usam desativar). |
| `DELETE /usuarios/{id}`               | Só admin. Exclusão **lógica** (status `inativo`): preserva o autor das publicações. |
| ~~`DELETE /categorias/{id}`~~         | **Removida na R13** (tipos de projeto fixos). |
| `DELETE /projetos/{id}`               | Novo. Só admin. Bloqueia (409) se houver publicações no projeto. |

## Classificação de projetos (tipo + Áreas do Conhecimento do CNPq)

- Todo projeto tem **tipo** (categoria: Ensino, Pesquisa, Extensão ou Indissociável) e **área do conhecimento**
  da tabela do CNPq (1.335 itens: 9 grandes áreas, 88 áreas, 366 subáreas, 872 especialidades).
- Ambos são **obrigatórios** para criar ou editar um projeto. A área precisa ser o **último nível disponível**
  daquele ramo: "Engenharia de Software" (especialidade), "Probabilidade e Estatística Aplicadas" (subárea sem
  especialidades) e "Educação Física" (área sem subáreas) são válidas; "Ciência da Computação" não é (falta a subárea).
- O código CNPq (8 dígitos) carrega a hierarquia; filtrar por qualquer nível inclui os níveis abaixo
  (`GET /projetos/?area=10300007` traz todos os projetos de Ciência da Computação).
- Projetos antigos ficam com **classificação pendente** até serem editados e classificados.
- **Publicações:** o projeto é **obrigatório** (RN-01). Uma publicação nova só pode ser vinculada a projeto
  **classificado e em andamento**; a publicação **herda o tipo** do projeto (o `categoria_id` enviado é ignorado) e,
  se o tipo do projeto mudar, as publicações dele acompanham. Publicações antigas sem projeto precisam escolher
  um ao serem editadas; as que já pertencem a um projeto concluído continuam editáveis.
- `GET /publicacoes/?area=<código>` e `GET /publicacoes/gestao?area=<código>` filtram pela área do projeto (qualquer nível).

| Método e rota | Observação |
|---|---|
| `GET /areas/` | Público. Sem parâmetro: grandes áreas. `?pai=<código>`: filhos diretos. |
| `GET /areas/busca?q=` | Público. Busca por nome (mín. 3 letras), com o caminho completo. |
| `GET /areas/{codigo}` | Público. Item com o caminho desde a grande área. |
| `GET /projetos/` | Filtros: `categoria_id`, `area` (qualquer nível), `status`, `busca`, `pendentes=true`. |
| `POST /projetos/` | Exige `categoria_id` e `area_codigo` (último nível). |
| `PUT /projetos/{id}` | O projeto precisa terminar com a classificação completa. |
| `GET /categorias/` | Público. Os quatro tipos fixos, na ordem Ensino, Pesquisa, Extensão, Indissociável (R13). |

Banco: a tabela `areas_conhecimento` e as colunas `projetos.categoria_id` / `projetos.area_codigo` são criadas
automaticamente ao iniciar o backend (sem apagar dados). O script `python -m scripts.migrar_classificacao --aplicar`
cria o tipo "Indissociável", deduz o tipo dos projetos antigos quando possível e lista os pendentes.

## Tipos de projeto fixos (R13, 22/11/2026)

- **Ensino, Pesquisa, Extensão e Indissociável** são fixos, definidos em `backend/app/core/tipos_projeto.py`
  (`Enum TipoProjeto`). Mudar a lista exige alterar esse arquivo.
- A tabela `categorias` continua no banco (projetos e publicações apontam para ela por `categoria_id`), mas é só
  **referência**: ao iniciar, o backend a **sincroniza** com o enum. Cria o que falta e corrige nome e descrição dos
  existentes no lugar, mantendo o id (ex.: "Extenção" → "Extensão"). **Não apaga** categorias fora da lista: elas
  aparecem num aviso no log (`Categorias fora da lista fixa…`) para o administrador decidir.
- Rotas: ficam `GET /categorias/` e `GET /categorias/{id}` (públicas). `POST /categorias/`, `PUT /categorias/{id}` e
  `DELETE /categorias/{id}` foram **removidas** (respondem `405`). A API passa de **48 para 45 rotas**.
- No app, saiu o item **"Categorias"** do painel do administrador.

## Equipe do projeto (Coordenador e Professores colaboradores) — RN-01

- Todo projeto tem **um Coordenador** e **zero ou mais Professores colaboradores** (tabela `projeto_professores`,
  criada automaticamente ao iniciar o backend, sem alterar as outras tabelas).
- O professor que cria o projeto vira o coordenador; o admin, ao criar, **precisa indicar** `coordenador_id`.
- **Editar o projeto** e **adicionar/remover colaboradores**: coordenador e admin. O colaborador avalia, mas não
  altera o projeto e **não sai por conta própria** (decisão do autor, 09/11).
- **Trocar o coordenador**: só o admin. O coordenador anterior **sai da equipe**; se o novo já era colaborador, é promovido.
- Só professores **ativos** entram na equipe.
- **Avaliar** (aprovar/devolver) e **editar publicações de outros autores**: só professores da equipe do projeto.
  A fila de revisão do professor mostra só os projetos dele; o admin vê tudo, mas continua sem avaliar (RN-07).
- **Regra de transição:** projeto antigo **sem coordenador** aceita avaliação de qualquer professor até o admin
  definir o coordenador; editar esse projeto, só o admin. Filtro: `GET /projetos/?sem_coordenador=true`.
- As rotas públicas mostram o coordenador e os colaboradores só com `id` e `nome` (sem e-mail).

| Método e rota | Observação |
|---|---|
| `POST /projetos/` | Professor vira coordenador. Admin envia `coordenador_id` (obrigatório). |
| `PUT /projetos/{id}` | Coordenador ou admin. |
| `GET /projetos/?meus=true` | Projetos em que o professor logado é da equipe (401 sem login). |
| `GET /projetos/?sem_coordenador=true` | Projetos antigos ainda sem coordenador. |
| `POST /projetos/{id}/colaboradores` | `{"usuario_id": 7}`. Coordenador ou admin. `409` se já for da equipe. |
| `DELETE /projetos/{id}/colaboradores/{usuario_id}` | Coordenador ou admin. O coordenador não é removido por aqui (`400`). |
| `PUT /projetos/{id}/coordenador` | `{"usuario_id": 7}`. Só admin. |
| `GET /usuarios/professores?busca=` | Professores ativos (professor e admin), para montar a equipe. |

## Arquivamento de projeto (RF-PRO-03) — Etapa 3, 09/11

- **Quem:** coordenador do projeto e admin. Rotas `POST /projetos/{id}/arquivar` e `POST /projetos/{id}/desarquivar`.
- **Bloqueio:** não arquiva (`409`) enquanto houver publicações em `rascunho`, `submetido` ou `em_correcao`;
  a mensagem lista o título e a situação de cada uma.
- **Projeto arquivado fica congelado** (decisão do autor): não pode ser editado, não muda a equipe nem o
  coordenador (`409`), não recebe publicações novas (`400`) e **suas publicações também não podem ser
  alteradas, excluídas nem ter arquivos mexidos — nem pelo admin** (`403`). Para corrigir: desarquivar,
  corrigir e arquivar de novo.
- **As publicações aprovadas continuam no catálogo público**; a resposta traz `projeto.arquivado = true`.
- O arquivamento é guardado em `arquivado_em` (data), **separado do status**: ao desarquivar, o projeto volta
  exatamente ao status que tinha (em andamento, concluído ou cancelado).
- `GET /projetos/` esconde os arquivados; `GET /projetos/?arquivados=true` inclui (usado no painel).
- Banco: a coluna `projetos.arquivado_em` é criada automaticamente ao iniciar o backend (sem apagar dados).

## Publicação arquivada e exclusão (RN-06, RF-PRO-02, RF-PRO-03) — Etapa 4, 09/11

- Estado novo **`arquivado`**, só para publicações **aprovadas**: sai do catálogo público (visitante recebe `404`),
  mas continua nas listas internas (`/minhas?status=arquivado`, `/gestao?status=arquivado`).
- `POST /publicacoes/{id}/arquivar` com `{"motivo": "..."}` (**motivo obrigatório**) e
  `POST /publicacoes/{id}/desarquivar` (volta a `aprovado` e reaparece no catálogo; o motivo é apagado).
- **Quem:** professores da equipe do projeto e admin. O motivo é visível só ao autor, professores e admin
  (mesma regra do parecer).
- **Congelada:** publicação arquivada não pode ser editada, ter arquivos alterados, ser excluída nem reenviada,
  por ninguém, até ser desarquivada. Se o **projeto** estiver arquivado, arquivar/desarquivar a publicação
  devolve `409` (desarquive o projeto primeiro).
- **Descartar = excluir** (decisão do autor): não existe estado "descartado" nem registro do descarte.
  O estudante exclui as próprias publicações em `rascunho` ou `em_correcao` (não as enviadas, aprovadas
  ou arquivadas); professor da equipe e admin excluem qualquer uma, exceto as arquivadas.
- Dashboard: `publicacoes_por_status.arquivado`.
- Banco: colunas `publicacoes.motivo_arquivamento` e `publicacoes.arquivado_em`, criadas ao iniciar o backend.
- **Antes de reverter o código desta etapa, desarquive as publicações arquivadas** (o código antigo não
  conhece o estado `arquivado`).

## Tipo de produto (RN-14) — Etapa E7a, 16/11

- Lista **fixa** de 21 tipos: os 20 do FORPROEX (*Extensão Universitária: Organização e Sistematização*, 2007,
  Quadro 9) + **"Material didático"** (acréscimo do TCC), com "Outros" por último. Definida em
  `backend/app/core/tipos_produto.py`; mudar a lista exige alterar esse arquivo.
- `GET /tipos-produto/` — público; devolve `codigo`, `nome` e `definicao`, na ordem de exibição.
- **Obrigatório ao criar** (`tipo_produto`, código da lista; inválido → `422`). Ao editar, pode ser trocado, mas não apagado.
- **Publicações antigas** ficam com `tipo_produto = null` ("tipo de produto pendente"): continuam no catálogo e,
  ao serem editadas, precisam escolher um tipo (`400` "Escolha o tipo de produto da publicação.").
- As respostas trazem `tipo_produto` (código) e `tipo_produto_nome`.
- Filtro `?tipo_produto=<código>` em `GET /publicacoes/`, `/publicacoes/minhas` e `/publicacoes/gestao`.
- Banco: coluna `publicacoes.tipo_produto`, criada automaticamente ao iniciar o backend (sem apagar dados).

## Instruções de uso (D5) — Etapa E5, 16/11

- Campo opcional `instrucoes_uso` (até 5.000 caracteres); texto em branco vira `null`; enviar vazio apaga.
- Incluído na busca (`?busca=`) do catálogo e das listas internas.

## Arquivos anexados (upload)

- Rota: `POST /publicacoes/{id}/produtos/` (multipart, campo `arquivo`); remover: `DELETE /produtos/{id}`.
- Quem pode: o autor enquanto a publicação está em `rascunho` ou `em_correcao`; professor e admin sempre.
- Tipos aceitos: **PDF, PNG, JPG/JPEG, DOCX, PPTX, XLSX, ZIP**. Limite: **20 MB** por arquivo (RNF-06).
  Configuráveis no `.env` (`UPLOAD_MAX_MB`, `UPLOAD_EXTENSOES`). Fora da regra: `400` (tipo/vazio) ou `413` (tamanho).
- Os arquivos ficam em `backend/uploads/` e são servidos em `/static/uploads/<nome-gerado>`; a lista vem em
  `produtos` no detalhe da publicação (RF-VIS-03).
- **RN-08:** no formulário, arquivos novos só são enviados depois que o usuário marca a declaração
  *"Declaro que tenho autorização para divulgar estes arquivos no repositório."*
  **Desde 19/11 (R5) a regra vale também na API:** o envio exige o campo de formulário
  `declaracao_autorizacao=true` junto com o `arquivo`; sem ele → `400` "É preciso aceitar a declaração de
  autorização de divulgação (RN-08)." e nada é gravado. A data e a hora do aceite ficam em
  `produtos.autorizacao_divulgacao_em` (UTC) e voltam em `autorizacao_divulgacao_em` na resposta e em `produtos`
  do detalhe. Arquivos enviados antes da regra ficam com `null` ("aceite não registrado"). No app, a aba
  Arquivos mostra "Autorização de divulgação aceita em dd/mm/aaaa" só para usuários logados.
  Banco: a coluna é criada automaticamente ao iniciar o backend (sem apagar dados).
- **RN-05 (decisão do autor, 09/11):** se uma publicação **já aprovada** tiver arquivos trocados ou editados
  (professor/admin), ela **não volta** para avaliação — a aprovação do professor continua valendo.

## Ajustes necessários no Flutter

1. **Telas internas (área logada) devem usar as rotas novas:**
   - Estudante → `GET /publicacoes/minhas` (aceita `status`).
   - Admin/professor → `GET /publicacoes/gestao` (aceita `status`).
   - A página pública/inicial continua em `GET /publicacoes/`.
2. **Comparações de perfil** — trocar `'bolsista'` por `'estudante'` e
   `'professor coordenador'` por `'professor'`. Exemplo em `publicacao_detail_screen.dart`:
   ```dart
   final isEstudante  = auth.perfil == 'estudante';
   final podeAvaliar  = auth.perfil == 'professor';                 // admin não avalia
   final podeGerir    = auth.perfil == 'professor' || auth.perfil == 'administrador';
   ```
3. **Tela de cadastro público** — remover o seletor de perfil: o backend sempre cria `estudante`.
   Professores e administradores passam a ser criados pelo painel do admin.
4. Usuário logado **antes** da atualização tem o perfil antigo dentro do token JWT;
   basta sair e entrar de novo.
