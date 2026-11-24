# Checkpoint do desenvolvimento — Dobras do Saber (rodada de design)

**Data:** 17/11/2026 · **Responsável:** Lucas Cantanhede Guerra
**Checkpoint anterior:** `Checkpoint_2026-11-17_alinhamento.md` (alinhamento TCC × software, E1–E9)
**Situação:** rodada de **usabilidade e design** concluída — avaliação heurística (Nielsen) do frontend,
correções dos grupos A e C, padrão visual (grupo D, guiado pelo protótipo do Figma) e harmonia dos cards.
Só o **frontend** mudou; backend, banco e regras de negócio ficaram iguais.
Testes: **147 no frontend** e **162 no backend**, todos passando.

---

## 1. Como a rodada foi conduzida
1. **Inspeção heurística pelo código** (somente leitura) + capturas de tela do autor → 19 problemas (P01–P19),
   classificados pelas 10 heurísticas de Nielsen e pela escala de severidade 0–4 (`Avaliacao_heuristica_2026-11-17.md`).
2. **Protótipo do Figma** (Figma Make) renderizado e comparado ao sistema: aproveitados fonte, campos, formulário em blocos,
   detalhe em abas e área de envio; descartado o que contradiz o sistema ou o TCC (`Prototipo_Figma_referencia.md`).
3. Correções em **etapas pequenas**, cada uma com plano e lista de arquivos, autorização, `flutter analyze`,
   testes automatizados, checklist manual e commit do autor.

## 2. Entregas
| Etapa | Entrega | Problemas / requisito |
|---|---|---|
| **A** | Mensagens de erro compreensíveis (sem "Exception:", erro de conexão e de servidor em linguagem simples); catálogo sem servidor mostra "Tentar novamente"; busca "por título, resumo ou conteúdo"; "Entrar"; Enter envia login e cadastro; títulos em padrão de frase e centralizados; "Enviar para avaliação" no detalhe com confirmação; espaço no fim da lista | P03, P04, P08, P11, P13 (texto), P14, P16, P18, P19 · H2, H4, H5, H7, H9 |
| **D1** | Fonte **Inter** incluída no app (4 pesos, licença OFL) e **escala tipográfica** de 5 tamanhos (12/13/15/18/22) no lugar de 130 tamanhos fixos; mínimo de 12 | P05 · H4, H8, RNF-05 |
| **D2** | **Ícones de contorno** padronizados, um por conceito (23 trocas) | P06 · H4 |
| **D3** | **Campo único no tema** (caixa contornada, foco verde, erro vermelho) com borda de contraste 3,27:1 (WCAG 1.4.11); barras e botões no **verde escuro** | P07 · H4, RNF-05 |
| **D4** | **Formulário de publicação em 4 blocos numerados** (Vínculo ao projeto · Identificação · Conteúdo · Arquivos), textos de ajuda, área tracejada de envio com tipos e limite; "Salvar rascunho" | H5, H6, H8 |
| **C** | Aviso **"Descartar alterações?"** ao sair do formulário com mudanças não salvas | P02 (sev. 3) · H3, H5 |
| **D5** | **Detalhe com cabeçalho e abas** (Resumo e conteúdo · Instruções de uso · Arquivos (n)); títulos na cor principal; **e-mail do autor só para usuários logados**; **só o primeiro nome do autor** | H8 · LGPD (minimização) |
| **D6** | **Card do catálogo clicável** por inteiro (foco visível, Enter abre); filtros de Projetos em duas linhas ("Situação" + "Mostrar só:") | P12, P10 · H7, H8 |
| **D7** | **Harmonia dos cards**: fundo levemente esverdeado, sombra suave, elevação ao passar o mouse, faixa por tipo de projeto, área em cinza neutro, rodapé com pasta e nome do projeto (sem "Projeto Projeto"), primeiro nome · ano, resumo em 2 linhas | H2, H6, H8 · RNF-05 (texto secundário 5,2:1) |

## 3. Decisões tomadas
| # | Decisão | Motivo |
|---|---|---|
| 1 | Selo **"Submetido"** mantido; a ação passou a "Enviar para avaliação" | Coerência com o texto do TCC |
| 2 | **Títulos centralizados** em todas as telas | Preferência do autor; consistência (H4) |
| 3 | Fonte **Inter dentro do app** (arquivo), e não pelo pacote `google_fonts` | Sem pacote novo, funciona sem internet, não chama servidores externos |
| 4 | **Cores mantidas**; barras e botões no **verde escuro `#00662B`** (7,15:1 com branco); `#00843A` para foco e destaques | Contraste maior (RNF-05) e uma cor só para as barras (H4) |
| 5 | **Nome do campo dentro da borda** (padrão do Flutter), não acima da caixa como no protótipo | Acessibilidade: é o nome anunciado pelo leitor de tela |
| 6 | "Salvar" → **"Salvar rascunho"** | Deixa claro que nada é enviado (H2) |
| 7 | **E-mail do autor só para usuários logados** | Minimização de dados pessoais (LGPD); hoje a regra está na tela — a API ainda envia o e-mail |
| 8 | **Só o primeiro nome do autor** no catálogo e no detalhe | Decisão do autor (privacidade) |
| 9 | **Faixa colorida por tipo de projeto** nos cards (Ensino verde, Pesquisa azul, Extensão laranja, Indissociável azul-petróleo) | Reconhecimento rápido (H6), sem depender só de cor (o tipo continua escrito) |
| 10 | Fundo `#EEF3F0` e texto secundário `#586678` | Destacar os cards sem borda pesada, mantendo ≥ 4,5:1 |
| 11 | Ficou de fora do protótipo: login por matrícula, downloads/visualizações, palavras-chave, 50 MB, lista antiga de tipos, `go_router`, arrastar e soltar | Contradizem o sistema/TCC ou exigiriam pacote novo |

## 4. Métricas
| Métrica | 17/11 (alinhamento) | **17/11 (design)** |
|---|--:|--:|
| Arquivos Dart (`frontend/lib`) | 39 | **41** (+ `app_fonte.dart`, `bloco_formulario.dart`) |
| Linhas de código Dart (sem linhas em branco) | 8.311 | **8.845** |
| Testes automatizados do frontend | 108 | **147** |
| Arquivos de teste do frontend | 9 | **13** (+ grupo A, tipografia, ícones, tema) |
| Linhas de teste do frontend | 1.475 | **1.771** |
| Testes automatizados do backend | 162 | **162** (sem alteração) |
| Rotas da API | 48 | **48** |
| Avisos do `flutter analyze` (só "info", nenhum erro) | 46 | **42** |

## 5. Situação da avaliação heurística
| Grupo | Itens | Situação |
|---|---|---|
| A. Correções rápidas | P03, P04, P08, P11, P14, P16, P18, P19 | ✅ |
| C. Proteção do formulário | P02 | ✅ |
| D. Padrão visual | P05, P06, P07, P10, P12 | ✅ (+ formulário em blocos, detalhe em abas, harmonia dos cards) |
| B. Responsividade (RNF-02) | P01 (filtros do catálogo somem ≤ 900 px), P09, P13 (cabeçalho), P17 | ⏳ próxima rodada |
| E. Ajuda | P15 | ⏳ por último |

**Resumo:** 14 dos 19 problemas corrigidos; 5 pendentes (P01, P09, P13, P15, P17). Dos 2 de severidade 3, P02 foi
corrigido e **P01** (filtros do catálogo no celular/tablet) continua pendente. P13 teve só o texto corrigido ("Entrar").

## 6. Linha para o Quadro 3 do TCC (seção 4.2)
| Incremento | Data | Principais entregas | Testes automatizados |
|---|---|---|---|
| *N+1* — Usabilidade e design | 17/11/2026 | Avaliação heurística (Nielsen) e correções; mensagens de erro compreensíveis; fonte Inter e escala tipográfica; ícones e campos padronizados; formulário em blocos com aviso de alterações não salvas; detalhe com abas; cards do catálogo clicáveis; privacidade do autor (e-mail só para logados, primeiro nome) | **309** (162 backend + 147 frontend) |

## 7. Texto sugerido para a seção de avaliação de usabilidade
> **Avaliação de usabilidade.** A interface foi avaliada por meio de **avaliação heurística** (NIELSEN; MOLICH, 1990;
> NIELSEN, 1994), na qual o sistema é inspecionado à luz de dez princípios gerais de usabilidade — visibilidade do estado
> do sistema; correspondência com o mundo real; controle e liberdade do usuário; consistência e padrões; prevenção de
> erros; reconhecimento em vez de memorização; flexibilidade e eficiência de uso; estética e design minimalista; ajuda
> para reconhecer, diagnosticar e corrigir erros; e ajuda e documentação. Cada problema encontrado foi associado à
> heurística violada e classificado pela escala de severidade de Nielsen (0 a 4).
>
> A inspeção percorreu todas as telas do sistema e identificou **19 problemas**: 2 de severidade 3 (grande), 11 de
> severidade 2 (pequeno) e 6 de severidade 1 (cosmético); nenhum de severidade 4. Entre os mais relevantes estavam a
> perda do conteúdo digitado ao sair do formulário sem aviso (controle e liberdade do usuário), mensagens de erro com
> termos técnicos (ajuda para corrigir erros), inconsistências de tipografia, ícones e campos (consistência e padrões) e
> o desaparecimento dos filtros do catálogo em telas estreitas (flexibilidade e eficiência).
>
> As correções foram feitas em etapas incrementais, apoiadas por um protótipo de alta fidelidade elaborado no Figma,
> e verificadas por testes automatizados de widget e de unidade — incluindo testes de contraste segundo a WCAG 2.2
> (texto ≥ 4,5:1; contorno de campos ≥ 3:1) — e por roteiros de verificação manual. Foram corrigidos **14 dos 19
> problemas**, entre eles o de maior impacto ao usuário (aviso de alterações não salvas). Permanecem como trabalho
> futuro a adaptação completa a celulares e tablets (incluindo os filtros do catálogo) e a ajuda contextual.

*(Se houver avaliadores externos, acrescentar o procedimento descrito em `Avaliacao_heuristica_2026-11-17.md`, seção
"Como documentar no TCC"; sem eles, registrar como limitação que a inspeção foi feita pelo autor.)*

## 8. Pendências
| Prioridade | Item |
|:-:|---|
| 🟠 | **Grupo B — responsividade (RNF-02)**: filtros do catálogo em celular/tablet (P01, sev. 3), linha de ações de Projetos (P09), cabeçalho do catálogo (P13), larguras padrão (P17). |
| 🟡 | Card do catálogo: tirar o tom acinzentado ao passar o mouse (efeito padrão do Flutter somado à elevação) — 1 linha. |
| 🟡 | E-mail do autor: a regra está só na tela; avaliar esconder também na API (backend). |
| 🟡 | Grupo E — ajuda ("Como funciona" e ajuda contextual). |
| 🟡 | Limpeza dos 42 avisos "info" do `flutter analyze` (`withOpacity`, `value` → `initialValue`). |
| 🟡 | `flutter run` com "The Dart compiler exited unexpectedly": usar `flutter clean` + `flutter pub get`; não atualizar o Flutter durante o TCC. |
| 🟡 | Edge (RNF-01) e Figura 2 do TCC — continuam do checkpoint anterior. |
| 🟡 | Dados cadastrados: "Extenção" → "Extensão" e "Historia da Mátematica" (corrigir pelo painel). |
