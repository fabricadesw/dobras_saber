# Segurança — pontos de atenção do Dobras do Saber

**Versão analisada:** `v1.0.3-tcc` · **Responsável:** Lucas Cantanhede Guerra · **Atualizado em:** 24/11/2026 (entrega à Fábrica de Software)
**Para quem é:** quem continuar o desenvolvimento ou for colocar o sistema em uso real (fábrica de software do campus).

O sistema foi construído como **trabalho de conclusão de curso** e validado com uma **base de demonstração
fictícia**. As decisões abaixo foram aceitáveis nesse contexto, mas **precisam ser resolvidas antes de o sistema
receber usuários e dados reais** ou de o repositório se tornar público. Cada item diz onde está o problema, por que
importa e como corrigir.

Legenda de prioridade:
- 🔴 **antes de qualquer uso real ou de abrir o repositório**;
- 🟠 **antes do uso real**;
- 🟢 **melhoria recomendada**.

---

## Resumo

| # | Ponto | Prioridade |
|:-:|---|:-:|
| S1 | `backend/.env` (com `SECRET_KEY` e senha do banco) estava versionado no Git do TCC | ✅ resolvido neste repositório |
| S2 | `config.py` tem `SECRET_KEY` e senha do banco **padrão** embutidas no código | 🔴 |
| S3 | Arquivos de `backend/uploads/` e `__pycache__` estavam versionados no Git do TCC | ✅ resolvido neste repositório |
| S4 | Recuperação de senha: código mostrado no terminal, sem envio de e-mail, guardado só na memória | 🔴 |
| S5 | Contas de demonstração com senha compartilhada e conhecida | 🔴 |
| S6 | Anexos servidos sem controle de acesso (`/static/uploads/…`) | 🟠 |
| S7 | Sem limite de tentativas de login | 🟠 |
| S8 | Backend conecta ao banco com o superusuário `postgres` | 🟠 |
| S9 | Exige HTTPS; CORS de desenvolvimento aceita `localhost` | 🟠 |
| S10 | Token de login não pode ser revogado antes de expirar | 🟢 |
| S11 | Registros de acesso contêm o IP dos usuários | 🟢 |
| S12 | Túnel rápido da apresentação deixa o sistema público enquanto está ligado | 🟢 |

---

## S1 ✅ `backend/.env` versionado no Git (resolvido neste repositório)

> **Situação em 24/11/2026:** este repositório da Fábrica de Software foi criado a partir da `v1.0.3-tcc` **sem o
> histórico** do repositório do TCC e **sem o `.env`**, e o `.gitignore` da raiz bloqueia `.env`. O texto abaixo
> descreve o problema original e serve de referência caso ele volte a acontecer. Os segredos que estavam naquele
> histórico eram só do ambiente de desenvolvimento do autor: **não os reutilize**. Gere `SECRET_KEY` e senhas
> novas em qualquer instalação.

**Onde:** `git status` mostra `M backend/.env`, ou seja, o arquivo é **rastreado** pelo Git. O `.gitignore` do
backend só ignora `logs/`.

**Por que importa:**
- O `.env` contém a `SECRET_KEY`, que assina os tokens de login, e a senha do banco.
- Quem tiver acesso ao repositório consegue **gerar um token de administrador válido** e entrar no banco, se ele estiver acessível.
- Mesmo que o arquivo seja removido depois, ele **continua no histórico** de todos os commits anteriores.

**Como corrigir:**
```bash
cd backend
git rm --cached .env                  # deixa de rastrear (o arquivo continua no disco)
echo ".env" >> .gitignore
git commit -m "Para de versionar o .env"
```
Depois, **troque todos os segredos** que já estiveram no histórico:
- gere uma nova `SECRET_KEY` com `python -c "import secrets; print(secrets.token_urlsafe(48))"`. Os logins ativos caem, o que é esperado;
- troque a senha do usuário do banco (`ALTER USER … PASSWORD '…';`).

Para apagar o arquivo também do histórico antes de publicar o repositório, use `git filter-repo --path backend/.env
--invert-paths`. Isso reescreve o histórico, então combine antes com quem tiver clones. Mesmo assim, **considere
comprometido** todo segredo que já esteve num commit e troque-o.

## S2 🔴 Segredos padrão em `backend/app/core/config.py`

**Onde:** `SECRET_KEY` tem um valor fixo no código, e `DATABASE_URL` tem padrão `postgres:postgres`.

**Por que importa:** se o `.env` faltar ou não tiver a variável, o sistema **sobe normalmente usando a chave
conhecida**. Qualquer pessoa que leu o código pode forjar tokens.

**Como corrigir:**
- remova os valores padrão de `SECRET_KEY` e `DATABASE_URL`, deixando-os sem padrão (`SECRET_KEY: str`). Assim o
  Pydantic recusa iniciar sem eles no `.env`;
- os testes (`conftest.py`) devem definir os próprios valores.

## S3 ✅ `uploads/` e `__pycache__` versionados (resolvido neste repositório)

> **Situação em 24/11/2026:** este repositório começou sem esses arquivos, e o `.gitignore` da raiz os bloqueia.
> O texto abaixo fica como referência.

**Onde:**
- 6 arquivos de anexo antigos de `backend/uploads/`;
- dezenas de `.pyc` em `__pycache__/`.

Registrado como limitação na etapa B3.2.

**Por que importa:**
- anexos são **conteúdo dos usuários** (podem conter dados pessoais ou obras de terceiros) e não podem ir para um repositório público;
- os `.pyc` só poluem o repositório.

**Como corrigir:**
```bash
git rm -r --cached backend/uploads backend/__pycache__ backend/app/*/__pycache__
printf "uploads/\n__pycache__/\n*.pyc\nvenv/\n" >> backend/.gitignore
git commit -m "Para de versionar anexos e arquivos compilados"
```
Antes de abrir o repositório, avalie também limpar o histórico com `git filter-repo`, como em S1.

## S4 🔴 Recuperação de senha em "modo de desenvolvimento"

**Onde:** `backend/app/api/usuarios.py`, rotas `/usuarios/esqueci-senha` e `/usuarios/redefinir-senha`.

**Como funciona hoje:**
- o código de recuperação é **impresso no terminal do backend** (`[MODO DE DESENVOLVIMENTO]`) e **não é enviado por e-mail**;
- fica guardado num dicionário **na memória** (`tokens_recuperacao`).

**Por que importa:**
- **o usuário real nunca recebe o código.** Só quem vê o terminal do servidor consegue redefinir a senha;
- se o backend reiniciar, os códigos pendentes se perdem;
- **com mais de um processo (`uvicorn --workers 2`) a recuperação falha**, porque o código pode ser criado num processo e conferido em outro. Por isso o `Implantacao.md` recomenda **um único processo** até isto ser resolvido.

O que já está correto, e deve ser mantido:
- código aleatório de 72 bits (`secrets.token_urlsafe(9)`);
- validade de 30 minutos e uso único;
- comparação em tempo constante;
- resposta genérica para e-mail inexistente.

**Como corrigir:**
- enviar o código por e-mail, pelo SMTP institucional, com as credenciais no `.env`;
- guardar o código **no banco**, numa tabela com e-mail, hash do código e validade, em vez de na memória;
- remover os `print`.

## S5 🔴 Contas de demonstração

**Onde:** a base de demonstração (Bloco B1). Todas as contas fictícias usam **a mesma senha**, e as credenciais
foram mostradas à banca.

**Como corrigir:** para uso real, **comece com um banco novo**, sem a base de demonstração, e crie o primeiro
administrador com senha forte. Se a base de demonstração for mantida num ambiente de teste, ela não deve ficar
acessível pela internet.

## S6 🟠 Anexos sem controle de acesso

**Onde:** `backend/main.py`, `app.mount("/static/uploads", StaticFiles(...))`.

**Por que importa:**
- qualquer pessoa que tenha o link de um anexo consegue baixá-lo, **inclusive de publicações em rascunho, em avaliação ou arquivadas**, sem login;
- os nomes são UUIDs aleatórios, o que torna difícil adivinhar o link, mas não impede quem já o recebeu.

**Como corrigir:** servir os anexos por uma rota da API, por exemplo `GET /produtos/{id}/arquivo`, que confira:
- se a publicação está aprovada e não arquivada; ou
- se o usuário logado tem permissão sobre ela (mesmas regras do `docs/Permissoes_API.md`).

## S7 🟠 Sem limite de tentativas de login

**Onde:** `/auth/login`. Não há limitação de tentativas nas dependências (`requirements.txt`) nem no Nginx.

**Por que importa:** permite tentar senhas em sequência (força bruta). As senhas são guardadas com **bcrypt**, que é
lento e ajuda, mas não substitui um limite.

**Como corrigir:** o mais simples é no Nginx (`limit_req_zone` e `limit_req` na rota `/api/auth/login`, por exemplo 5
tentativas por minuto por IP). Também se pode usar uma biblioteca no FastAPI.

## S8 🟠 Banco acessado com o superusuário `postgres`

**Onde:** o `DATABASE_URL` do `.env` usa o usuário `postgres`.

**Por que importa:** se alguém conseguir executar comandos pelo backend, terá **poder total** sobre o servidor de
banco, incluindo outros bancos.

**Como corrigir:** crie um usuário próprio, dono só do banco do sistema:
```sql
CREATE USER dobras WITH PASSWORD '<senha forte>';
ALTER DATABASE dobras_do_saber OWNER TO dobras;
-- e transfira a posse das tabelas existentes para "dobras"
```
Depois, use esse usuário no `DATABASE_URL`.

## S9 🟠 HTTPS e CORS

- **HTTPS é obrigatório fora do `localhost`.** O login guarda o token com `flutter_secure_storage`, que no navegador
  só funciona em contexto seguro. Além disso, sem HTTPS a senha trafega legível na rede.
- **CORS:** o `.env` de desenvolvimento aceita `localhost` em qualquer porta (`BACKEND_CORS_ORIGIN_REGEX`). Em produção:
  - deixe a regex vazia;
  - liste em `BACKEND_CORS_ORIGINS` só o domínio real;
  - com o Nginx servindo frontend e API no mesmo endereço (`deploy/nginx/`), o CORS nem chega a ser usado.

## S10 🟢 Token sem revogação

O token JWT vale **120 minutos** (`ACCESS_TOKEN_EXPIRE_MINUTES`). Sair do sistema apaga o token **no navegador**,
mas quem tiver copiado o token consegue usá-lo até ele expirar. **Trocar a senha também não invalida** tokens já
emitidos.

O que já ajuda: `backend/app/api/deps.py` busca o usuário no banco a cada requisição. Por isso:
- uma conta **desativada** é bloqueada imediatamente (403);
- uma mudança de **perfil** vale na hora.

Se necessário:
- reduzir a validade;
- incluir no token uma "versão" do usuário que muda ao trocar a senha;
- manter uma lista de tokens revogados.

## S11 🟢 IPs nos registros de acesso

O uvicorn registra cada requisição com o **IP do usuário**, um dado pessoal pela LGPD e pela IN 16/2026 do IFRS. Hoje
isso só aparece no terminal. Num servidor, o `systemd` guarda esses registros no `journal`.

Defina:
- por quanto tempo esses registros ficam guardados;
- quem pode acessá-los.

O arquivo `logs/erros.log` (RNF-08) já fica fora do Git.

## S12 🟢 Túnel da apresentação

O túnel rápido da Cloudflare (`docs/Implantacao.md`) torna o sistema **público na internet** enquanto estiver
ligado: qualquer pessoa com o endereço acessa. É aceitável para a apresentação, com base fictícia e por pouco tempo.

**Não use o túnel rápido com dados reais.** Para uso contínuo, use o servidor institucional com HTTPS.

---

## O que já está bem resolvido (manter)

- Senhas guardadas com **bcrypt**, nunca em texto.
- Permissões por perfil e por equipe conferidas **no backend** em cada rota (`docs/Permissoes_API.md`, testes de RBAC).
- Upload com **lista de extensões** e **tamanho máximo** (`UPLOAD_EXTENSOES`, `UPLOAD_MAX_MB`), com arquivos
  renomeados para UUID.
- Declaração de autorização de divulgação (RN-08) registrada no envio de anexos.
- Registro de erros com rotação (`logs/`), fora do Git.
- Roteiro de cópia de segurança e recuperação (`docs/Backup_e_recuperacao.md`).

## Checklist antes do uso real

- [x] S1: `.env` fora do Git (repositório novo); em cada instalação, gerar segredos novos
- [ ] S2: sem segredos padrão no `config.py`
- [x] S3: `uploads/` e `__pycache__` fora do Git (repositório novo)
- [ ] S4: recuperação de senha por e-mail, com código no banco
- [ ] S5: banco novo, sem contas de demonstração
- [ ] S6: anexos servidos com verificação de permissão
- [ ] S7: limite de tentativas de login
- [ ] S8: usuário próprio no banco
- [ ] S9: HTTPS com domínio institucional e CORS restrito
- [ ] Backup agendado (`docs/Backup_e_recuperacao.md`) e política de guarda dos registros (S11)
