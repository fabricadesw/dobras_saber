# Cópia de segurança, recuperação e registro de erros — Dobras do Saber

**Requisito:** RNF-08 — *"O sistema deve registrar os erros relevantes e permitir procedimentos de cópia de
segurança e recuperação dos dados."*
**Atualizado em:** 16/11/2026 (etapa E3)

O sistema guarda dados em **três lugares**, e um backup completo precisa dos três:

| O quê | Onde | Por que importa |
|---|---|---|
| Banco de dados (usuários, projetos, equipes, publicações, pareceres, áreas do CNPq) | PostgreSQL (`DATABASE_URL` no `.env`) | Todo o conteúdo e o histórico do repositório. |
| Arquivos anexados | pasta `backend/uploads/` | O banco guarda só o nome do arquivo; o arquivo em si fica nesta pasta. |
| Configuração | `backend/.env` | Endereço do banco, `SECRET_KEY` e demais parâmetros. **Contém segredos.** |

Nos comandos abaixo, troque `<usuario>`, `<banco>` e `<servidor>` pelos valores do seu `DATABASE_URL`
(`postgresql://<usuario>:<senha>@<servidor>:5432/<banco>`). Os comandos rodam na pasta `backend/`.

---

## 1. Fazer a cópia de segurança

```bash
DATA=$(date +%Y-%m-%d_%H%M)
mkdir -p ~/backups_dobras

# 1) Banco de dados (formato próprio do PostgreSQL, compactado)
pg_dump -U <usuario> -h <servidor> -d <banco> -F c -f ~/backups_dobras/banco_$DATA.dump

# 2) Arquivos anexados
tar -czf ~/backups_dobras/uploads_$DATA.tar.gz uploads/

# 3) Configuração (guarde em local seguro: contém a SECRET_KEY e a senha do banco)
cp .env ~/backups_dobras/env_$DATA
chmod 600 ~/backups_dobras/env_$DATA
```

Boas práticas:
- Faça a cópia **antes de qualquer atualização** do sistema (foi o que fizemos antes de cada etapa que mudou o banco).
- Mantenha **uma cópia fora do servidor** (outro computador, disco externo ou nuvem institucional).
- O arquivo do banco e o dos anexados devem ser **do mesmo momento**, para não haver publicação apontando para arquivo inexistente.

## 2. Recuperar a partir da cópia

> Atenção: a recuperação **substitui** os dados atuais pelos da cópia. Pare o backend (uvicorn) antes.

```bash
# 1) Banco de dados (--clean apaga as tabelas atuais antes de recriar)
pg_restore -U <usuario> -h <servidor> -d <banco> --clean --if-exists ~/backups_dobras/banco_<DATA>.dump

# 2) Arquivos anexados
rm -rf uploads/
tar -xzf ~/backups_dobras/uploads_<DATA>.tar.gz

# 3) Configuração (só se o .env tiver sido perdido)
cp ~/backups_dobras/env_<DATA> .env
```

Depois, inicie o backend normalmente. As migrações automáticas (`app/db/migracoes.py`) acrescentam as colunas
e tabelas que faltarem, sem apagar dados — por isso uma cópia de uma versão anterior também pode ser recuperada.

## 3. Testar se a cópia funciona (recomendado a cada mês)

Uma cópia só é confiável depois de recuperada com sucesso. Teste num **banco separado**, sem tocar no real:

```bash
createdb -U <usuario> -h <servidor> dobras_teste_restauracao
pg_restore -U <usuario> -h <servidor> -d dobras_teste_restauracao ~/backups_dobras/banco_<DATA>.dump
psql -U <usuario> -h <servidor> -d dobras_teste_restauracao \
     -c "SELECT COUNT(*) AS publicacoes FROM publicacoes;" \
     -c "SELECT COUNT(*) AS usuarios FROM usuarios;"
dropdb -U <usuario> -h <servidor> dobras_teste_restauracao
```

As contagens devem bater com as do sistema no momento da cópia (veja o Dashboard do painel).

## 4. Cópia automática diária (opcional)

Com o `cron` do Linux (`crontab -e`), por exemplo todo dia às 2h, guardando os últimos 14 dias:

```cron
0 2 * * * cd /caminho/para/dobras-do-saber/backend && pg_dump -U <usuario> -d <banco> -F c -f ~/backups_dobras/banco_$(date +\%F).dump && tar -czf ~/backups_dobras/uploads_$(date +\%F).tar.gz uploads/ && find ~/backups_dobras -type f -mtime +14 -delete
```

Para o `pg_dump` não pedir senha no `cron`, use o arquivo `~/.pgpass` (permissão `600`) com a linha
`<servidor>:5432:<banco>:<usuario>:<senha>`.

---

## 5. Registro de erros

- **Arquivo:** `backend/logs/erros.log` (pasta configurável por `LOG_DIR` no `.env`). A pasta é criada ao iniciar
  o backend; o arquivo só aparece depois do primeiro erro.
- **Rotação:** cada arquivo vai até `LOG_MAX_MB` (padrão 1 MB); os antigos viram `erros.log.1`, `erros.log.2`…
  até `LOG_ARQUIVOS` (padrão 5). Os mais antigos são apagados automaticamente.
- **O que é registrado:** erros 500 e exceções inesperadas, com data/hora, método, rota e o rastro (*traceback*).
- **O que não é registrado:** erros esperados de uso (400, 401, 403, 404, 409), senhas, tokens, corpo das
  requisições, parâmetros da URL e o IP de quem acessou (LGPD).
- **O que o usuário vê:** *"Ocorreu um erro interno. O problema foi registrado; tente novamente mais tarde."* (RNF-09).
- A pasta `logs/` está no `.gitignore`: os registros ficam só no servidor.

Comandos úteis:

```bash
tail -n 50 logs/erros.log          # últimos registros
tail -f logs/erros.log             # acompanhar em tempo real
grep -c "Exceção não tratada" logs/erros.log   # quantos erros no arquivo atual
```

Ao encontrar um erro: anote a data/hora e a rota, reproduza o passo no sistema e corrija; os testes automatizados
(`pytest -q`) devem continuar passando depois da correção.
