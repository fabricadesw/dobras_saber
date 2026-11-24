# Checkpoint — Bloco B (preparação para capturas e seções 6.4, 6.5 e 6.8 do TCC)

**Data:** 23/11/2026 · **Responsável:** Lucas Cantanhede Guerra
**Versão final do software:** **`v1.0.3-tcc`**, commit **`be92c6f`** (23/11/2026 14:14:34 −03:00)
**Repositório:** `https://github.com/MacuxiDev/Dobras-do-saber` (privado; branch `master`; previsto para se tornar
código aberto via fábrica de software do campus)

---

## 1. Resumo

O Bloco B deveria ser só de dados, configuração, verificação e documentação. **Uma mudança de código foi
indispensável e autorizada:** a **R14**, que gerou a `v1.0.3-tcc`. Ela permite que a banca teste o sistema no próprio
celular (seção 3, B7).

| Etapa | Assunto | Situação |
|---|---|---|
| B1 | Limpeza e base de demonstração | ✅ concluída |
| B2 | Produto real | ✅ concluída (autorização dos dados confirmada pelo autor) |
| B3 | CORS e arquivos versionados | ✅ CORS verificado; versionados registrados como limitação (+ `.env`, ver S1) |
| B4 | Navegadores | ✅ Edge 158 (1–14), Firefox 159.0-1 (1–15) e, na B7, Android e iPhone 12/Safari |
| B5 | Versionamento | ✅ tags `v1.0-tcc` → `v1.0.3-tcc` conferidas no GitHub |
| B6 | Capturas de tela | ✅ 36 capturas organizadas |
| B7 | Decisão de implantação | ✅ notebook + Nginx + túnel HTTPS; `docs/Implantacao.md` e `docs/Seguranca.md` |

## 2. Código: o que mudou desde a `v1.0.2-tcc`

Commit `be92c6f`, 5 arquivos, **um único arquivo de código**:

| Arquivo | Mudança |
|---|---|
| `frontend/lib/core/app_config.dart` | **R14:** endereço da API definido no build (`--dart-define=API_URL=/api`). Sem o parâmetro, o comportamento é o anterior (`http://127.0.0.1:8000` na web). |
| `deploy/nginx/dobras-banca.conf` | Novo: Nginx na porta 8090, entrega o build web e repassa `/api/` ao backend. |
| `docs/Implantacao.md` | Novo: decisão B7, roteiro do dia da apresentação (3 terminais), contingência e roteiro para servidor. |
| `docs/Seguranca.md` | Novo: 12 pontos de atenção (S1–S12) com prioridade e correção, e checklist antes do uso real. |
| `docs/Teste_navegadores.md` | Resultados do Edge, do Firefox 159.0-1 e dos celulares; texto sugerido para o TCC. |

**Backend sem alteração** desde a `v1.0.2-tcc`.

**Verificação da R14:**
- `flutter analyze`: as mesmas **23 "info"**, nenhum erro;
- `flutter test`: **194 aprovados**;
- backend: **174 testes** (não alterado);
- total: **368 testes**;
- **45 rotas** de API (inalterado).

### Histórico de versões (tags no GitHub)

| Tag | Commit |
|---|---|
| `v1.0-tcc` | `bd700de` |
| `v1.0.1-tcc` | `6290364` |
| `v1.0.2-tcc` | `c929980` (congelamento de 22/11) |
| **`v1.0.3-tcc`** | **`be92c6f`** (R14, 23/11) |

## 3. Resultados por etapa

### B1: base de demonstração
- O autor apagou projetos e publicações de teste.
- O script `base_demonstracao.py` (fora do repositório, via API) criou a base fictícia:
  - renomeou as contas de teste com nomes fictícios;
  - criou 3 projetos e 6 publicações em vários estados (aprovar, devolver → corrigir → aprovar, submeter, devolver).
- Contas preservadas: ids 1, 10, 11 e 12.
- Erros de digitação: **0**. Tipo de produto pendente: **0**.

### B2: produto real
- Projeto **"O Pensamento Computacional e Dobraduras"**:
  - tipo Extensão; coordenação: Aline de Bona;
  - área: Ciências Exatas e da Terra › Ciência da Computação › Teoria da Computação › Análise de Algoritmos e Complexidade de Computação.
- Publicação **"O Pensamento Computacional e Dobraduras"** (id 19):
  - tipo Capítulo de livro, autor Lucas, **aprovada**;
  - anexo `CapituloLucas.pdf` (1,3 MB), com aceite da RN-08 em 23/11/2026.
- O autor confirmou que todos os dados exibidos estão autorizados.

### B3: CORS e arquivos versionados
- **B3.1 CORS** conferido com `curl`:
  - a origem `http://localhost:8080` recebe `access-control-allow-origin`;
  - uma origem estranha não recebe.
- **B3.2 (opção B):** os anexos de `backend/uploads/` e os `__pycache__` versionados ficam registrados como limitação, a remover antes de abrir o repositório.
- Na B7 constatou-se que o **`backend/.env` também está versionado**. Ver `docs/Seguranca.md`, S1 e S3.

### B4: navegadores (`docs/Teste_navegadores.md`)

| Navegador | Versão | Data | Resultado |
|---|---|---|---|
| Google Chrome | estável vigente | out–nov/2026 | ✅ todo o desenvolvimento |
| Microsoft Edge | 158.0.4370.33 | 22/11 | ✅ itens 1–14 (leitor de tela não verificado) |
| Mozilla Firefox | 159.0-1 | 23/11 | ✅ itens 1–15 na `v1.0.2-tcc` |
| Navegador do Android | vigente | 23/11 | ✅ uso completo pelo túnel, em 5G e Wi-Fi (`v1.0.3-tcc`) |
| Safari, iPhone 12 | vigente | 23/11 | ✅ uso completo pelo túnel, em 5G e Wi-Fi, com cadastro de projeto e de publicação (`v1.0.3-tcc`) |

O registro do backend no teste dos celulares mostra:
- acessos de três redes: Wi-Fi doméstico e duas operadoras móveis;
- logins nos três perfis;
- `POST /projetos/ 201` (projeto 10) e inclusão de colaborador;
- `PUT` e `submeter` da publicação 29;
- nenhum erro 5xx.

Não houve capturas de tela deste teste.

### B5: versionamento
Tags conferidas com `git ls-remote --tags origin` (seção 2).

### B6: capturas
**36 capturas** em `~/Documentos/projeto_dobras/capturas_tcc_final/`, com `INDICE.md` (arquivo original e legenda
sugerida). Os originais estão preservados em `capturas/`.

| Faixa | Conteúdo |
|---|---|
| 01–02 | Login (computador e celular) |
| 03–10 | Catálogo, filtros e detalhe do produto real |
| 11–17 | Formulário: vínculo e identificação, RN-08 pendente e aceita, versão celular, descartar alterações |
| 18–27 | Avaliação: fila do professor, ações, aprovar (diálogo e resultado), devolver com parecer, em correção, visão do admin |
| 28–32 | Dashboard, menu do painel e gestão de usuários |
| 33–36 | Projetos: lista, cadastro com área CNPq, equipe |

- Larguras: computador ~1325 px CSS (a 34 tem ~1060 px); celular 390 px CSS; densidade 2×.
- Decisões do autor:
  - usar as imagens **como estão**, sem borrões, com todos os dados autorizados;
  - a imagem 12 (título rolado no campo) é mantida;
  - os números do dashboard (28–29) retratam um momento intermediário da base, o que foi aceito como detalhe estético.

### B7: implantação (`docs/Implantacao.md`)
- **Decisão:** a apresentação roda no notebook do autor.
  - O Nginx (porta 8090) entrega o frontend e a API (`/api/`) num único endereço.
  - O **Cloudflare Tunnel (túnel rápido)** publica esse endereço em **HTTPS válido**.
  - A banca acessa pelo **celular**, por QR code, em qualquer rede.
- **Motivo técnico:**
  - o login usa `flutter_secure_storage`, que no navegador exige contexto seguro (HTTPS ou `localhost`);
  - página HTTPS não chama API HTTP;
  - o endereço da API era fixo, o que exigiu a R14.
- **Roteiro do dia:**
  - 3 terminais: backend (fica aberto), conferência e túnel (fica aberto);
  - QR code pelo Chrome;
  - contingência para os erros 530 e 502, falta de internet e uso no próprio notebook.
- **Servidor permanente:** fica a cargo da **fábrica de software do campus** (roteiro na seção 6 do `Implantacao.md`).
- **Licença:** **pendente**, a definir com a fábrica de software ou o NIT. Opções: MIT, GPL-3.0, AGPL-3.0.
- **Segurança:** `docs/Seguranca.md` lista o que resolver antes do uso real. Os itens 🔴 são:
  - `.env` versionado;
  - segredos padrão no `config.py`;
  - `uploads/` e `__pycache__` versionados;
  - recuperação de senha em modo de desenvolvimento;
  - contas de demonstração.

## 4. Números para o capítulo 8

**Base de demonstração ao fim da B6** (consulta de 23/11/2026, antes do teste nos celulares):

| Item | Valor |
|---|---|
| Projetos | **4**, um de cada tipo (Ensino, Extensão, Indissociável, Pesquisa), nenhum arquivado |
| Publicações | **9**: 7 aprovadas, 1 submetida, 1 em correção |
| Tipos de produto | jogo educativo 2 · manual 2 · material didático 2 · artigo 1 · capítulo de livro 1 · relatório técnico 1 |
| Tipo de produto pendente / erros de digitação | 0 / 0 |
| Contas ativas | **12**: 1 administrador, 6 professores, 5 estudantes |
| Publicações com arquivo | 3 |

O teste nos celulares (B7) acrescentou o projeto 10 e a publicação 29. Os números acima permanecem como referência.

**Software:**
- testes: 174 backend + 194 frontend = **368**;
- **45** rotas de API;
- `flutter analyze` com **23** "info" e 0 erros.

## 5. Dados para a seção 6.8 (ambiente e disponibilização)

| Item | Valor |
|---|---|
| Versão apresentada | `v1.0.3-tcc` (commit `be92c6f`, 23/11/2026) |
| Repositório | `github.com/MacuxiDev/Dobras-do-saber` (privado) |
| Máquina | Notebook ASUS TUF Gaming F16 (FX607VJ), Ubuntu 26.04 |
| Banco | PostgreSQL 18.6 |
| Backend | Python 3.14 · FastAPI 0.143.0 · Starlette 1.7.0 · SQLAlchemy 2.1.4 · Pydantic 2.14.1 · Uvicorn 0.54.0 · PyJWT 2.15.1 · bcrypt 5.0.0 · psycopg 3.3.6 |
| Frontend | Flutter web · http ^1.6.0 · flutter_secure_storage ^11.2.0 · provider ^6.1.5 · jwt_decoder ^2.0.1 · url_launcher ^6.3.1 · file_picker ^13.3.2 |
| Publicação | Nginx 1.28.3 (porta 8090) + cloudflared 2026.11.1 (túnel rápido, HTTPS) |
| Decisão | Apresentação local com acesso remoto por túnel; implantação institucional prevista pela fábrica de software do campus |

A versão do Flutter/Dart SDK não foi registrada. Se a seção 6.8 for citá-la, rode `flutter --version`.

## 6. Pendências

1. **Texto do TCC:** onde o texto cita `v1.0.2-tcc` como versão final, atualizar para **`v1.0.3-tcc`**. O texto sugerido em `docs/Teste_navegadores.md` (seção 6) já inclui os celulares.
2. **Ensaio da apresentação** um ou dois dias antes (`docs/Implantacao.md`, seção 4). Se possível, tirar 2 capturas no iPhone/Safari.
3. **Licença:** consultar a fábrica de software ou o NIT.
4. **Antes de entregar o repositório:** itens 🔴 do `docs/Seguranca.md`, incluindo um repositório sem o histórico antigo (por causa do `.env`).
5. **Opcional:** área do projeto de robótica aparece como "Outra" (sugestão: 10304010 Hardware).
