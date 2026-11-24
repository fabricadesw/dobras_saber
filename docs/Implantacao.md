# Implantação — Dobras do Saber

**Versão:** `v1.0.3-tcc` (R14) · **Responsável:** Lucas Cantanhede Guerra · **Atualizado em:** 24/11/2026
**Decisão (Bloco B7):** apresentação a partir do notebook do autor, publicada na internet por um **túnel HTTPS**
(Cloudflare Tunnel), para que a banca teste **no próprio celular**. A implantação em servidor fica a cargo da
**fábrica de software do campus** (seção 6).

---

## 1. Por que esta solução

| Restrição | Consequência |
|---|---|
| O login guarda o token com `flutter_secure_storage`, que no navegador usa a criptografia do navegador e **só funciona em contexto seguro** (`https://` ou `localhost`). | Pelo IP da rede (`http://192.168…`) o login falha. O celular precisa de **HTTPS válido**. |
| Uma página em HTTPS não pode chamar uma API em HTTP (conteúdo misto). | Frontend **e** API precisam estar no mesmo endereço HTTPS. |
| Até a v1.0.2-tcc o endereço da API era fixo (`http://127.0.0.1:8000`). | **R14:** o endereço passou a ser definido no build (`--dart-define=API_URL=/api`). Sem o parâmetro, nada muda no desenvolvimento. |

**Teste de validação (23/11/2026):** acesso pelo túnel em **Android** e **iPhone 12 (Safari)**, pela rede móvel
**5G** e pelo **Wi-Fi**; navegação, login e uso nos diferentes papéis, com **cadastro de um projeto** e **cadastro de
uma publicação** feitos pelo celular. Sem falhas.

## 2. Arquitetura da apresentação

```
 Celular (4G/5G ou Wi-Fi)                         Notebook do autor
 ───────────────────────                          ─────────────────────────────────────────────────────
 https://xxxx.trycloudflare.com  ──► Cloudflare ──► cloudflared ──► Nginx :8090 ─┬─ /      → /var/www/dobras (build web)
                                    (HTTPS válido)   (terminal 3)                 └─ /api/  → uvicorn 127.0.0.1:8000 (terminal 1)
                                                                                                └─ PostgreSQL :5432
```

- Tudo responde num **único endereço**, então o CORS não entra em jogo.
- O **Apache2** que já existe no notebook ocupa a porta 80. Ele não interfere: o Dobras usa a 8090.
- O endereço `trycloudflare.com` é **descartável**: muda a cada vez que o túnel é iniciado e morre quando ele para.

## 3. Preparação única (já feita em 23/11/2026)

Só repita esta seção numa máquina nova, ou a parte 3.2 quando o código do frontend mudar.

### 3.1 Ferramentas
```bash
sudo apt install nginx
cd /tmp && wget https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-amd64.deb
sudo dpkg -i cloudflared-linux-amd64.deb
```
Versões usadas: Nginx 1.28.3 e cloudflared 2026.11.1.

### 3.2 Build do frontend e publicação no Nginx
```bash
cd ~/Documentos/projeto_dobras/dobras-do-saber/frontend
flutter build web --release --dart-define=API_URL=/api
sudo mkdir -p /var/www/dobras
sudo rm -rf /var/www/dobras/*
sudo cp -r build/web/. /var/www/dobras/
```
O Nginx não lê pastas dentro de `/home`, por isso o build é copiado para `/var/www/dobras`.

### 3.3 Configuração do Nginx
```bash
cd ~/Documentos/projeto_dobras/dobras-do-saber
sudo cp deploy/nginx/dobras-banca.conf /etc/nginx/sites-available/dobras-banca
sudo ln -s /etc/nginx/sites-available/dobras-banca /etc/nginx/sites-enabled/
sudo rm -f /etc/nginx/sites-enabled/default   # o site padrão usa a porta 80, já ocupada pelo Apache2
sudo nginx -t
sudo systemctl enable --now nginx
```
O Nginx fica como serviço e **sobe sozinho** quando o notebook liga.

---

## 4. ROTEIRO DO DIA DA APRESENTAÇÃO — 3 terminais

> **Antes de sair de casa:** notebook carregado, carregador na bolsa e celular com dados móveis (serve de roteador
> se a internet do local falhar).
> **No local:** notebook **na tomada** e **suspensão automática desligada** (*Configurações → Energia*). Os terminais
> 1 e 3 ficam **abertos a apresentação inteira**: fechar qualquer um deles derruba o sistema.

### Terminal 1: backend (fica rodando)
```bash
cd ~/Documentos/projeto_dobras/dobras-do-saber/backend
source venv/bin/activate
uvicorn main:app --host 127.0.0.1 --port 8000
```
Esperado: `Application startup complete.` Não use `--reload` na apresentação.

### Terminal 2: conferência (pode fechar depois)
```bash
systemctl is-active nginx                                                         # esperado: active
curl -s -o /dev/null -w "%{http_code}\n" http://localhost:8090/api/categorias/    # esperado: 200
```
- Se o Nginx não estiver ativo: `sudo systemctl start nginx`.
- Se der `502`: o backend do terminal 1 não está no ar.

### Terminal 3: túnel (fica rodando)
```bash
cloudflared tunnel --url http://localhost:8090
```
1. Copie o endereço `https://….trycloudflare.com` do quadro "Your quick Tunnel has been created!".
2. Espere cerca de 20 segundos e confira no terminal 2:
   ```bash
   curl -sI https://ENDERECO.trycloudflare.com | head -1        # esperado: HTTP/2 200
   ```
3. Abra o endereço no **Chrome do notebook** → *Compartilhar → Criar QR code* e mostre o QR code à banca, na tela
   ou no projetor.

### Contas para a banca (base de demonstração)

Todas usam a senha de demonstração definida na B1.

| Papel | Contas |
|---|---|
| Administrador | conta do autor |
| Professor | Bruno Carvalho (coordena a Oficina de Redação), Diego Rocha (Sensores e Robótica), Fábio Teles (Matemática Inclusiva), Carla Mendes, Elisa Prado |
| Estudante | Ana Souza (Oficina de Redação), Gabriel Lima (Sensores e Robótica), Helena Nunes (Matemática Inclusiva) — lista completa em *Painel → Usuários* |

Os dados que passam pelo túnel atravessam a Cloudflare. A base é fictícia; não use senhas reais.

### Ao terminar
`Ctrl+C` no terminal 3 (túnel) e depois no terminal 1 (backend). O Nginx pode continuar ligado.

---

## 5. Contingência

| Problema | O que fazer |
|---|---|
| Celular mostra "site não encontrado" logo no início | Esperar 20–30 s; ativar e desativar o modo avião e tentar de novo (o celular guardou a resposta de antes do endereço existir). |
| Erro **530** da Cloudflare | O túnel caiu. Rode de novo o terminal 3, que gera um **endereço novo**, e mostre o QR code novo. |
| Erro **502** | O backend parou. Rode de novo o terminal 1. |
| Internet do local fora do ar ou bloqueando | Ligar o roteador (hotspot) do celular e conectar o notebook nele; reiniciar o túnel. |
| Nada funciona fora do notebook | A banca testa **no próprio notebook** em `http://localhost:8090` (funciona sem internet) e as capturas de tela do autor ficam como apoio. |

**Ensaio:** repita o roteiro completo **um ou dois dias antes**, com um celular no 4G/5G.

---

## 6. Para a fábrica de software do campus (implantação em servidor)

Roteiro para quem for publicar o sistema num servidor permanente. O que muda em relação à apresentação:

1. **Domínio e HTTPS:**
   - um nome fixo (ex.: `dobras.osorio.ifrs.edu.br`) apontando para o servidor;
   - certificado com Let's Encrypt (`certbot --nginx`) ou o certificado institucional;
   - o túnel deixa de ser necessário.
2. **Nginx:**
   - partir de `deploy/nginx/dobras-banca.conf`;
   - `listen 443 ssl` com o certificado e `server_name` com o domínio;
   - redirecionar a porta 80 para 443.
3. **Backend como serviço (`systemd`):** `uvicorn main:app --host 127.0.0.1 --port 8000`, executado por um usuário
   próprio na pasta `backend/`, com reinício automático. Use **um único processo**: enquanto a recuperação de senha
   guardar o código na memória, `--workers 2` ou mais faz a recuperação falhar (`docs/Seguranca.md`, S4).
4. **`.env` novo:** criado a partir do `.env.example`, nunca copiado do desenvolvimento:
   - `SECRET_KEY` gerada de novo;
   - senha forte para o banco;
   - `BACKEND_CORS_ORIGINS=["https://<domínio>"]`;
   - `BACKEND_CORS_ORIGIN_REGEX=` vazio.
5. **Frontend:** `flutter build web --release --dart-define=API_URL=/api` e cópia para a pasta servida pelo Nginx.
6. **Backup:** seguir o `docs/Backup_e_recuperacao.md` (banco + `uploads/` + `.env`), com rotina agendada e uma
   cópia fora do servidor.
7. **Privacidade:**
   - com usuários reais, o tratamento de dados segue a IN 16/2026 do IFRS;
   - o servidor institucional é o local adequado.

**Segurança:** antes do uso real, resolver os itens 🔴 e 🟠 pendentes de **`docs/Seguranca.md`**. Os principais:
- segredos padrão no `config.py`;
- recuperação de senha ainda em modo de desenvolvimento;
- anexos servidos sem controle de acesso.

**Entrega à fábrica (24/11/2026):** feita neste repositório, a partir da `v1.0.3-tcc`:
- sem o histórico de commits do TCC (que continha o `.env`);
- sem `.env`, `uploads/` e `__pycache__`;
- com `.gitignore` na raiz, `README.md`, `CONTRIBUTING.md` e licença MIT.

**Licença:** MIT (definida pelo autor; arquivo `LICENSE` na raiz).

## 7. Limitações conhecidas desta forma de apresentação

- O túnel rápido da Cloudflare **não tem garantia de disponibilidade** e o endereço muda a cada execução. Serve
  para demonstração, não para uso contínuo.
- O sistema só fica acessível enquanto o notebook estiver ligado, com os terminais 1 e 3 abertos e com internet.
