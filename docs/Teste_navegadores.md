# Teste em navegadores — Dobras do Saber (RNF-01)

**Requisito:** RNF-01 — *"A aplicação deve funcionar nos navegadores Google Chrome, Mozilla Firefox e Microsoft Edge,
em suas versões vigentes no período de desenvolvimento."*
**Etapa:** E8 (atualizado na R10 e no Bloco B) · **Responsável:** Lucas Cantanhede Guerra · **Atualizado em:** 23/11/2026
**Versão testada por último:** `v1.0.3-tcc` (celulares Android e iPhone pelo túnel HTTPS, 23/11/2026)

---

## 1. Como rodar a versão de produção para o teste

O `flutter run -d chrome` só abre o Chrome. Para testar nos três navegadores, use a versão de produção (a que seria publicada):

```bash
# Backend (outro terminal), dentro de backend/ com o venv ativo
uvicorn main:app --reload

# Frontend
cd frontend
flutter build web
cd build/web
python3 -m http.server 8080
```

Cada servidor fica no **seu próprio terminal** (os dois ocupam o terminal enquanto estão no ar).

Abra **`http://localhost:8080`** em cada navegador. O CORS aceita `localhost` em qualquer porta (E2).

> ⚠️ **Não abra pelo `0.0.0.0:8080`** que o `http.server` mostra no terminal, nem pelo IP da rede: fora de `localhost`
> (ou de um endereço `https`) o navegador marca a página como "Não seguro" e bloqueia a cifragem que o app usa para
> guardar o login — o catálogo até aparece, mas **o login falha**. (Encontrado no teste do Edge, 20/11.)

Para testar de **outro computador ou de celulares** (a partir da `v1.0.3-tcc`): use o arranjo Nginx + túnel HTTPS
descrito em `docs/Implantacao.md`, com o build `--dart-define=API_URL=/api`. Não é preciso editar o código nem o CORS.

## 2. Roteiro

| # | Item | Requisito |
|:-:|---|---|
| 1 | O catálogo abre, com cards, contador e logotipo. | RF-VIS-01 |
| 2 | Os filtros funcionam: tipo de projeto, tipo de produto, área do conhecimento, projeto e busca. | RF-VIS-02 |
| 3 | O detalhe abre, e "Abrir / baixar" abre o anexo numa nova aba. | RF-VIS-03 |
| 4 | Login e saída. | RF-GER-01 |
| 5 | "Esqueci minha senha", nos dois passos. | RF-GER-01 |
| 6 | Nova publicação: tipo de produto, instruções de uso, anexar arquivo (seletor do sistema) e declaração da RN-08. | RF-EST-02, RN-08, RN-14 |
| 7 | Enviar para avaliação; aprovar e devolver como professor da equipe. | RF-PRO-02, RN-02 |
| 8 | Arquivar e desarquivar uma publicação, com motivo. | RF-PRO-03, RN-06 |
| 9 | Painel → Projetos: diálogo Equipe e filtro "Arquivados". | RF-PRO-04, RF-PRO-05 |
| 10 | Teclado: percorrer o login e o formulário só com Tab e Enter. | RNF-05 (WCAG 2.1.1) |
| 11 | Zoom de 200%: texto legível e nada cortado. | RNF-05 (WCAG 1.4.4) |
| 12 | Tela estreita (modo responsivo, Ctrl+Shift+M): o layout se adapta. | RNF-02 |
| 13 | Mensagens de erro legíveis (ex.: senha errada no login). | RNF-09 |
| 14 | Recarregar a página (F5) com login feito: a sessão continua. | RF-GER-01 |
| 15 | Leitor de tela (Orca/NVDA) lê os botões do catálogo. | RNF-05 (WCAG 4.1.2) |

## 3. Resultados

| Navegador | Versão | Sistema | Data | Resultado |
|---|---|---|---|---|
| Google Chrome | (estável vigente) | Linux (Ubuntu) | out–nov/2026 | ✅ usado durante todo o desenvolvimento (`flutter run -d chrome`) e nos roteiros dos checkpoints |
| Mozilla Firefox | **159.0** | Linux (Ubuntu) e Windows | 17/11/2026 | ✅ itens 1 a 15 aprovados nos dois sistemas (item 15 só em Linux, Orca) — versão anterior aos incrementos 6 e 7 |
| Microsoft Edge | **158.0.4370.33** | Linux (Ubuntu) | 20–22/11/2026 | ✅ itens 1 a 14 aprovados na versão final (22/11); item 15 (leitor de tela) não verificado |
| Mozilla Firefox | **159.0-1** | Linux (Ubuntu) | 23/11/2026 | ✅ **itens 1 a 15 aprovados na versão final `v1.0.2-tcc`**, com a base de demonstração (Bloco B4); capturas de tela guardadas pelo autor |
| Navegador do celular | (vigente) | Android | 23/11/2026 | ✅ uso completo pelo túnel HTTPS (`v1.0.3-tcc`), em 5G e Wi-Fi — ver seção 4 |
| Safari | (vigente) | iOS (iPhone 12) | 23/11/2026 | ✅ uso completo pelo túnel HTTPS (`v1.0.3-tcc`), em 5G e Wi-Fi, incluindo cadastro de projeto e de publicação — ver seção 4 |

### Detalhe por item (Firefox 159.0)

| # | Linux | Windows | Observação |
|:-:|:-:|:-:|---|
| 1 | ✅ | ✅ | |
| 2 | ✅ | ✅ | |
| 3 | ✅ | ✅ | |
| 4 | ✅ | ✅ | |
| 5 | ✅ | ✅ | |
| 6 | ✅ | ✅ | |
| 7 | ✅ | ✅ | |
| 8 | ✅ | ✅ | |
| 9 | ✅ | ✅ | |
| 10 | ✅ | ✅ | |
| 11 | ✅ | ✅ | |
| 12 | ✅ | ✅ | Funciona; as melhorias de layout em tela estreita foram feitas nas etapas R1–R3 (19/11) — ver seção 4. |
| 13 | ✅ | ✅ | |
| 14 | ✅ | ✅ | |
| 15 | ✅ | — | Orca (Linux). |

### Microsoft Edge 158.0.4370.33 (Linux)
Em 20/11 o autor registrou o carregamento do catálogo (item 1) e a autenticação (item 4), e identificou que a aplicação
precisa ser aberta por `http://localhost:8080` (pelo `0.0.0.0` o login falha — aviso na seção 1). Em 22/11 o autor
percorreu o roteiro na versão final: **itens 1 a 14 aprovados**; o item 15 (leitor de tela) não foi verificado no Edge.

### Mozilla Firefox 159.0-1 na versão final `v1.0.2-tcc` (Linux, 23/11/2026)
Roteiro aplicado com a base de demonstração (4 projetos, 7 publicações; contas fictícias), incluindo os recursos das
etapas R1–R13: tela de carregamento, busca sem acentos e faixa de filtros ativos (itens 1–2), aceite da RN-08 no anexo
(item 6), fluxo completo de envio, devolução com parecer, reenvio, aprovação, arquivamento e exclusão (itens 7–8),
painel sem "Categorias" e menu "⋮" no modo responsivo (itens 9 e 12) e a resposta genérica da recuperação de senha
para e-mail inexistente (item 13).

| # | Resultado | # | Resultado | # | Resultado |
|:-:|:-:|:-:|:-:|:-:|:-:|
| 1 | ✅ | 6 | ✅ | 11 | ✅ |
| 2 | ✅ | 7 | ✅ | 12 | ✅ |
| 3 | ✅ | 8 | ✅ | 13 | ✅ |
| 4 | ✅ | 9 | ✅ | 14 | ✅ |
| 5 | ✅ | 10 | ✅ | 15 | ✅ (Orca) |

## 4. Responsividade (RNF-02) — 21/11/2026

**Verificação manual:** o autor redimensionou a janela do navegador (Chrome, Linux) da largura de computador até a de
celular, percorrendo as telas: **nenhum elemento sobreposto ou cortado** e troca correta entre os três modos
(celular < 600 px, tablet 600–1024 px, computador ≥ 1024 px).

**Verificação automatizada** (testes de widget, rodam a cada `flutter test`):
- **todas as telas** desenhadas a **360 px** (14 testes; falham se algo ultrapassar a largura — R3);
- catálogo a **390 px** (filtros pelo botão "Filtros (n)" e painel inferior), **800 px** (tablet) e **1400 px**
  (computador, barra de pesquisa com no máximo 480 px — R1, R9b);
- painel do estudante a **390 px** (gaveta) e a **1400 px** (menu lateral — R9e).

**Larguras de referência para repetir o teste** (Chrome/Edge: F12 → Ctrl+Shift+M → "Responsivo"):
320, 360, 390, 412 (celulares) · 599→600 (celular → tablet) · 768, 820 (tablets) · 1023→1024 (tablet → computador) ·
1280, 1366, 1920 (computadores) · 844 × 390 (celular deitado). Zoom de 200% em 1366 px deve levar ao modo tablet sem
cortes (WCAG 1.4.4 e 1.4.10).

**Celulares reais (23/11/2026, `v1.0.3-tcc`):** pelo IP da rede o login falha (mesmo motivo do aviso da seção 1). Com
a R14 (endereço da API definido no build), o sistema foi servido pelo Nginx do notebook e publicado por um túnel
HTTPS (Cloudflare), como descrito em `docs/Implantacao.md`. Testado num **Android** e num **iPhone 12 (Safari)**, pela
rede móvel **5G** e pelo **Wi-Fi**: navegação no catálogo, login e uso nos diferentes papéis, com **cadastro de um
projeto** e **cadastro de uma publicação** feitos pelo celular, sem falhas. Sem capturas de tela deste teste.

## 5. Pendências e observações

- Os três navegadores do RNF-01 estão verificados: Chrome (todo o desenvolvimento), Edge 158 (22/11, itens 1–14) e
  Firefox 159 (17/11 na versão anterior e 23/11 na versão final `v1.0.2-tcc`, itens 1–15).
- Edge: o item 15 (leitor de tela) não foi verificado; a acessibilidade com leitor de tela está coberta pelo Firefox + Orca.
- Safari: verificado no **iOS (iPhone 12)** em 23/11/2026 (fora do RNF-01, mas é o navegador que parte da banca e dos
  usuários usará no celular); Safari no macOS não foi testado.
- O teste nos celulares (23/11) foi feito por uso livre nos diferentes papéis, não item a item do roteiro da seção 2.

## 6. Para o texto do TCC

Sugestão de redação:
> *"A aplicação foi verificada por meio de um roteiro de 15 itens, cobrindo os fluxos principais e critérios de
> acessibilidade (teclado, ampliação de 200% e leitor de tela), no Google Chrome, ao longo de todo o desenvolvimento,
> no Microsoft Edge 158 (exceto o leitor de tela) e no Mozilla Firefox 159 — este último em Linux e Windows e,
> novamente, sobre a versão final do software (v1.0.2-tcc) —, sem falhas. A adaptação a diferentes tamanhos de tela
> (RNF-02) foi verificada manualmente, redimensionando a janela do navegador da largura de computador até a de
> celular, e por testes automatizados que desenham todas as telas numa largura de 360 pixels e falham caso algum
> elemento ultrapasse a tela. Por fim, a versão apresentada (v1.0.3-tcc) foi acessada por celulares reais — Android e
> iPhone (Safari) —, pela rede móvel e pelo Wi-Fi, por meio de um túnel HTTPS, incluindo o cadastro de projeto e de
> publicação."*
