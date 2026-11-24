# Como contribuir — Dobras do Saber

Bem-vindo(a)! Este guia é para quem vai continuar o sistema na Fábrica de Software do IFRS Campus Osório:
bolsistas, estudantes e professores. Comece pelo [`README.md`](README.md) para rodar o sistema e depois volte aqui.

## 1. Antes de mexer no código
1. Rode o sistema localmente e faça o fluxo completo: cadastro, projeto, publicação, avaliação e catálogo
   (`README.md`, seção "Como rodar").
2. Rode os testes e confirme que **todos passam** antes da sua primeira alteração.
3. Leia:
   - [`docs/Permissoes_API.md`](docs/Permissoes_API.md): as regras de quem pode o quê;
   - [`docs/Seguranca.md`](docs/Seguranca.md): o que ainda falta antes do uso real.

## 2. Fluxo de trabalho
- **Uma tarefa = uma issue.** Descreva o problema ou a funcionalidade e, se houver, o requisito ou regra (ex.: `RF-GER-01`, `RN-08`, `S4`).
- **Uma branch por tarefa**, a partir da `main`:
  - `feature/<assunto>` para funcionalidade nova;
  - `fix/<assunto>` para correção;
  - `docs/<assunto>` para documentação.
- **Pull request para a `main`**, com:
  - o que mudou e por quê;
  - como testar;
  - a issue relacionada (`Closes #N`).

  Peça revisão de outra pessoa da fábrica antes de juntar.
- **Commits pequenos**, com mensagem em português, no imperativo. Ex.: `Envia código de recuperação por e-mail`.
- **Versões:** use tags `vMAIOR.MENOR.CORREÇÃO`. A primeira versão da fábrica parte da `v1.0.3-tcc`; a próxima pode
  ser `v1.1.0`.

## 3. Regras do código
- **Testes junto com a mudança.** Todo PR mantém `pytest` (backend), `flutter test` e `flutter analyze` (frontend)
  sem falhas, e funcionalidade nova vem com teste novo.
  - No backend, os testes usam SQLite em memória (`backend/tests/conftest.py`).
  - No frontend, os testes de widget usam uma API falsa (`frontend/test/widget/apoio/api_falsa.dart`).
- **Permissões ficam no backend.** O frontend só esconde botões; quem decide é a API (`backend/app/api/deps.py` e
  `permissoes.py`). Se uma regra de acesso mudar, atualize `docs/Permissoes_API.md` e os testes de permissão.
- **Mudanças no banco.** O projeto **não usa Alembic**. Colunas novas em tabelas existentes são acrescentadas por
  `backend/app/db/migracoes.py`, de forma **idempotente** (pode rodar várias vezes) e **sem apagar dados**. Siga esse
  padrão ou proponha a adoção do Alembic numa tarefa própria.
- **Configuração só no `.env`.** Nada de senhas, chaves ou endereços fixos no código; acrescente a variável em
  `backend/app/core/config.py` e no `backend/.env.example`.
- **Interface:**
  - textos em português;
  - mensagens de erro compreensíveis;
  - acessibilidade (rótulos para leitor de tela, navegação por teclado, contraste);
  - telas que funcionem a 360 px de largura, o que os testes de `telas_estreitas_test.dart` verificam.

## 4. O que nunca vai para o Git
- `backend/.env`;
- arquivos de `backend/uploads/`;
- cópias do banco;
- `venv/`, `__pycache__/`, `frontend/build/`.

O `.gitignore` da raiz bloqueia esses caminhos. **Não o contorne** com `git add -f`.
Se um segredo for enviado por engano, **troque o segredo** (apagar o commit não basta) e avise a coordenação.

## 5. Primeiras tarefas sugeridas
Em ordem de prioridade. Os detalhes de cada `S` estão em [`docs/Seguranca.md`](docs/Seguranca.md).

| # | Tarefa | Ref. |
|:-:|---|---|
| 1 | Remover os valores padrão de `SECRET_KEY` e `DATABASE_URL` em `config.py` (o sistema deve recusar iniciar sem `.env`) | S2 |
| 2 | Recuperação de senha por **e-mail** (SMTP institucional), com o código guardado **no banco** em vez de na memória | S4 |
| 3 | Servir anexos por uma rota da API que confira a permissão, em vez de `/static/uploads` público | S6 |
| 4 | Limitar tentativas de login (Nginx `limit_req` ou middleware) | S7 |
| 5 | Usuário próprio no PostgreSQL, sem usar o superusuário `postgres` | S8 |
| 6 | Trocar `value:` por `initialValue:` nos campos de formulário (avisos do `flutter analyze`) | — |
| 7 | Avaliar a adoção do Alembic para migrações | — |
| 8 | Regra de e-mail institucional no cadastro (decisão adiada no TCC) | `Permissoes_API.md` |
| 9 | Implantação no servidor do campus com HTTPS e domínio próprio | `Implantacao.md` §6 |

## 6. Documentação
- Mudou uma regra, rota ou procedimento? **Atualize o documento correspondente** em `docs/` no mesmo PR.
- `docs/historico/` guarda o diário do desenvolvimento do TCC. **Não edite** esses arquivos; eles registram como as
  decisões foram tomadas.

## 7. Dúvidas
Abra uma issue com o rótulo `dúvida`. O histórico completo do TCC está resumido em `docs/historico/` e na seção
"Créditos" do README.
