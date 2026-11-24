# Dobras do Saber

Repositório institucional dos **projetos de ensino, pesquisa e extensão do IFRS Campus Osório**. O sistema reúne num
só lugar o que os projetos produzem: materiais didáticos, jogos educativos, capítulos de livro, relatórios, manuais
e outros produtos. Qualquer pessoa pode consultar e baixar esses produtos, e eles passam por **avaliação de um
professor** antes de serem publicados.

O nome homenageia o projeto **"O Pensamento Computacional e Dobraduras"**, coordenado pela professora Aline de Bona,
de onde o sistema nasceu.

> **Origem:** Trabalho de Conclusão de Curso de Lucas Cantanhede Guerra (IFRS Campus Osório, 2026). Este repositório
> parte da versão **`v1.0.3-tcc`**, a versão apresentada à banca, e foi entregue à **Fábrica de Software do campus**
> para continuidade.
>
> **Situação:** produto mínimo viável, funcional e testado (368 testes automatizados), validado com dados
> fictícios. **Ainda não está pronto para uso com dados reais.** Leia [Segurança](#segurança) antes de implantar.

---

## Sumário
1. [O que o sistema faz](#o-que-o-sistema-faz)
2. [Tecnologias](#tecnologias)
3. [Estrutura do repositório](#estrutura-do-repositório)
4. [Como rodar no seu computador](#como-rodar-no-seu-computador)
5. [Testes](#testes)
6. [Documentação](#documentação)
7. [Segurança](#segurança)
8. [Como contribuir](#como-contribuir)
9. [Créditos e licença](#créditos-e-licença)

---

## O que o sistema faz

### Perfis
| Perfil | O que pode fazer |
|---|---|
| **Visitante** (sem login) | Navegar no catálogo, filtrar e buscar, ver detalhes e baixar arquivos dos produtos **aprovados**. |
| **Estudante** | Tudo do visitante, mais cadastrar publicações nos projetos e enviá-las para avaliação. |
| **Professor** | Criar e coordenar projetos, montar a equipe e **avaliar** (aprovar ou devolver com parecer) as publicações dos projetos da sua equipe. |
| **Administrador** | Gerenciar usuários (aprovar cadastros de professor, ativar e desativar), projetos e publicações, e ver o painel com estatísticas. **Não avalia publicações** (regra RN-07). |

A matriz completa, rota por rota, está em [`docs/Permissoes_API.md`](docs/Permissoes_API.md).

### Ciclo de vida de uma publicação
```
rascunho ──enviar──► submetido ──aprovar──► aprovado  (aparece no catálogo público)
    ▲                    │                     │
    │          devolver (parecer obrigatório)  └─ arquivar (motivo obrigatório) ⇄ desarquivar
    │                    ▼                        (arquivada, sai do catálogo; campo arquivado_em)
    └──corrigir──── em_correcao ──reenviar──► submetido
```
O `status` guarda `rascunho`, `submetido`, `em_correcao` ou `aprovado`. O arquivamento é registrado à parte
(`arquivado_em` e `motivo_arquivamento`, regra RN-06). Os projetos também podem ser arquivados.

### Classificação
- **Tipo de projeto** (lista fixa): Ensino, Pesquisa, Extensão e Indissociável.
- **Área do conhecimento:** tabela oficial do CNPq, com 1.335 áreas importadas automaticamente de `backend/data/areas_cnpq.json`.
- **Tipo de produto:** 22 tipos da classificação de produtos de extensão do FORPROEX, como artigo, capítulo de livro, jogo educativo, manual, material didático, relatório técnico, aplicativo e audiovisual (`backend/app/core/tipos_produto.py`).

### Regras que vale conhecer
- Um anexo só é aceito se o autor marcar a **declaração de autorização de divulgação** (RN-08).
- O parecer do professor só aparece para o autor, os professores e o administrador.

---

## Tecnologias

| Camada | Tecnologia |
|---|---|
| Backend (API REST) | **Python 3.12+** (desenvolvido em 3.14) · FastAPI · SQLAlchemy 2 · Pydantic 2 · Uvicorn · PyJWT · bcrypt |
| Banco de dados | **PostgreSQL** (desenvolvido em 18). Os testes usam SQLite em memória. |
| Frontend | **Flutter Web** (Dart SDK ≥ 3.13) · provider · http · flutter_secure_storage · file_picker · url_launcher |
| Publicação | Nginx (exemplo em `deploy/nginx/`) |

As versões exatas estão em `backend/requirements.txt` e `frontend/pubspec.yaml`.

---

## Estrutura do repositório

```
.
├── backend/                  API (FastAPI)
│   ├── main.py               ponto de entrada: cria tabelas, aplica ajustes, registra rotas
│   ├── app/
│   │   ├── api/              rotas (um arquivo por recurso) e permissões (deps.py, permissoes.py)
│   │   ├── core/             configuração (.env), segurança, perfis, tipos de projeto e de produto
│   │   ├── db/               conexão e migracoes.py (ajustes de esquema idempotentes)
│   │   ├── models/           tabelas (SQLAlchemy)
│   │   └── schemas/          formatos de entrada e saída (Pydantic)
│   ├── scripts/              criar_admin.py e migrações pontuais
│   ├── data/areas_cnpq.json  áreas do conhecimento do CNPq
│   ├── tests/                testes (pytest)
│   ├── .env.example          modelo de configuração
│   └── requirements*.txt
├── frontend/                 aplicação web (Flutter)
│   ├── lib/
│   │   ├── core/             configuração (app_config.dart), tema, cores, layout responsivo
│   │   ├── models/           modelos de dados
│   │   ├── providers/        estado (login, publicações, painel)
│   │   ├── services/         chamadas à API
│   │   └── views/            telas (catálogo, login, formulários, painel)
│   └── test/                 testes de unidade e de widget
├── deploy/nginx/             configuração de exemplo do Nginx
└── docs/                     documentação (índice em docs/README.md)
```

---

## Como rodar no seu computador

Pré-requisitos: **Git**, **Python 3.12+**, **PostgreSQL** e **Flutter** (com o Chrome).
Os comandos abaixo são para Linux. No Windows, troque `source venv/bin/activate` por `venv\Scripts\activate`.

### 1. Banco de dados
Crie um banco vazio. As tabelas são criadas sozinhas na primeira vez que o backend sobe.
```bash
sudo -u postgres psql -c "CREATE DATABASE dobras_do_saber;"
```

### 2. Backend
```bash
cd backend
python3 -m venv venv
source venv/bin/activate
pip install -r requirements-dev.txt

cp .env.example .env
# edite o .env:
#   DATABASE_URL=postgresql://<usuario>:<senha>@localhost:5432/dobras_do_saber
#   SECRET_KEY=<gere com: python -c "import secrets; print(secrets.token_urlsafe(48))">

uvicorn main:app --reload
```
- A API sobe em `http://127.0.0.1:8000`, com a documentação interativa (Swagger) em **`http://127.0.0.1:8000/docs`**.
- Na primeira execução, o backend cria as tabelas, importa as áreas do CNPq e cria os 4 tipos de projeto.

### 3. Primeiro administrador
O cadastro público não cria administradores. Em outro terminal, também dentro de `backend/` e com o venv ativo:
```bash
python -m scripts.criar_admin --email admin@exemplo.com --nome "Administrador"
# a senha é pedida no terminal, sem aparecer na tela
```

### 4. Frontend
```bash
cd frontend
flutter pub get
flutter run -d chrome
```
O app abre no Chrome e chama a API em `http://127.0.0.1:8000`. Para testar o fluxo completo:
1. Entre como administrador.
2. Cadastre um professor pela tela de cadastro e aprove-o em *Painel → Usuários*.
3. Com o professor, crie um projeto.
4. Cadastre um estudante e, com ele, crie uma publicação no projeto e envie para avaliação.
5. Volte ao professor e avalie a publicação.

> **Importante:** abra sempre por `localhost` (ou por HTTPS). Pelo IP da rede (`http://192.168…`) o **login
> falha**, porque o navegador só permite guardar o token com segurança em contexto seguro.

### Versão de produção (build web)
O endereço da API é definido no build:
```bash
flutter build web --release --dart-define=API_URL=/api
```
Com `API_URL=/api`, frontend e API ficam no mesmo endereço, atrás do Nginx (`deploy/nginx/dobras-banca.conf`).
O passo a passo completo, incluindo o acesso por celular usado na apresentação do TCC e o roteiro para servidor,
está em [`docs/Implantacao.md`](docs/Implantacao.md).

---

## Testes

```bash
# Backend: 174 testes, não precisa de PostgreSQL (usa SQLite em memória)
cd backend && source venv/bin/activate && pytest

# Frontend: 194 testes de unidade e de widget, mais a análise estática
cd frontend && flutter test && flutter analyze
```
Estado na `v1.0.3-tcc`:
- **368 testes aprovados**;
- `flutter analyze` com 23 avisos do tipo "info" e nenhum erro;
- os testes de widget desenham todas as telas a 360 px de largura e falham se algo ficar cortado.

**Rode os testes antes de cada commit.** Toda funcionalidade nova deve vir com teste.

---

## Documentação

O índice completo está em [`docs/README.md`](docs/README.md). Para começar:

| Documento | Para quê |
|---|---|
| [`docs/Permissoes_API.md`](docs/Permissoes_API.md) | Quem pode fazer o quê, rota por rota |
| [`docs/Seguranca.md`](docs/Seguranca.md) | **Pontos a resolver antes do uso real** (S1–S12) |
| [`docs/Implantacao.md`](docs/Implantacao.md) | Build, Nginx, HTTPS e roteiro para servidor |
| [`docs/Backup_e_recuperacao.md`](docs/Backup_e_recuperacao.md) | Cópia de segurança do banco e dos anexos; registro de erros |
| [`docs/Teste_navegadores.md`](docs/Teste_navegadores.md) | Roteiro de 15 itens e resultados (Chrome, Firefox, Edge, Android, iPhone) |

---

## Segurança

O sistema foi feito e validado como TCC, com dados fictícios. **Antes de qualquer uso real**, resolva os itens 🔴 e 🟠
de [`docs/Seguranca.md`](docs/Seguranca.md). Os principais:

- **Segredos padrão** em `backend/app/core/config.py`: sem `.env`, o sistema sobe com uma chave conhecida.
- **Recuperação de senha em modo de desenvolvimento:** o código aparece no terminal do servidor e não é enviado por e-mail.
- **Anexos** servidos em `/static/uploads/…` sem verificação de permissão.
- **Sem limite** de tentativas de login.
- Banco acessado com o superusuário `postgres`.

O que já está resolvido:
- senhas com bcrypt;
- permissões conferidas no backend em cada rota;
- limites de tamanho e de extensão no upload;
- registro de erros;
- roteiro de backup.

**Nunca versione o `.env` nem a pasta `uploads/`.** O `.gitignore` da raiz já os bloqueia. Este repositório começou
**sem o histórico** do repositório do TCC justamente porque aquele histórico continha um `.env`.

---

## Como contribuir

Leia o [`CONTRIBUTING.md`](CONTRIBUTING.md). Ele traz o fluxo de trabalho (branches, testes, documentação) e uma lista de
**primeiras tarefas sugeridas**.

---

## Créditos e licença

- **Desenvolvimento original:** Lucas Cantanhede Guerra (TCC, IFRS Campus Osório, 2026).
- **Projeto de origem:** "O Pensamento Computacional e Dobraduras", coordenação da Prof.ª Aline de Bona.
- **Continuidade:** Fábrica de Software do IFRS Campus Osório.

O histórico de desenvolvimento do TCC (versões `v1.0-tcc` a `v1.0.3-tcc`) está registrado no repositório original do
autor e resumido em [`docs/historico/`](docs/historico/).

Distribuído sob a **licença MIT**: veja [`LICENSE`](LICENSE).
