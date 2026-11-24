# Checkpoint do desenvolvimento — Dobras do Saber

**Data:** 09/11/2026 (tarde) · **Responsável:** Lucas Cantanhede Guerra
**Checkpoint anterior:** `Checkpoint_2026-11-09.md` (classificação CNPq, Entregas 1 e 2)
**Situação:** **edição de publicações e anexos concluídos** (Fases A, B e C) e testados na interface.
Backend com **89 testes automatizados passando**.

---

## 1. O que foi feito nesta etapa

A edição de publicações tinha sido implementada e **revertida em 03/11** (conflito do `file_picker` 10 com o
`flutter_secure_storage` 11 e tela branca por cache). Nesta etapa ela foi refeita em três fases menores,
cada uma com commit próprio e, quando havia pacote novo, com `flutter pub add --dry-run` antes de gravar.

| Fase | Entrega | Resultado |
|------|---------|-----------|
| **A** | Edição de texto | Botão **Editar** no detalhe (o estudante vê **Refazer** quando a publicação foi devolvida). Tela "Editar Publicação" reaproveita o formulário. Dois botões: **Salvar** (fica em rascunho/correção) e **Enviar para avaliação** (com confirmação). Professor/admin editando publicação de outra pessoa vê só "Salvar alterações". Título "Último parecer do professor". Sem pacote novo. |
| **B** | Validação de upload e exibição dos arquivos | Backend: só PDF, PNG, JPG/JPEG, DOCX, PPTX, XLSX e ZIP, até **20 MB** (RNF-06), configurável no `.env`; erros `400` (tipo/vazio) e `413` (tamanho). Detalhe da publicação ganha a seção **Arquivos** com tipo, tamanho e botão **Abrir / baixar** (`url_launcher` 6.3.3). |
| **C** | Anexar pelo formulário | Botão **Anexar arquivo** (vários de uma vez), lista de arquivos atuais e novos, remoção com aviso de pendência, recusa local de arquivos vazios ou acima de 20 MB, e **declaração obrigatória de autorização de divulgação** (RN-08). Pacote `file_picker` 13.3.2 — dry-run limpo, sem alterar versões existentes. |

Verificado na tela em 09/11: publicação aprovada "Redações Perfeitas" com `logo.png` (PNG · 115 KB) listado e
"Abrir / baixar" funcionando.

### Decisões tomadas com o autor nesta etapa
1. **Salvar e enviar são ações separadas**: o estudante só envia para avaliação quando tiver certeza.
2. **RN-08**: arquivos novos só são enviados com a caixa *"Declaro que tenho autorização para divulgar estes
   arquivos no repositório."* marcada.
3. **RN-05 (exceção)**: publicação **já aprovada** que tenha arquivos trocados por professor/admin **não volta**
   para avaliação — a aprovação do professor continua valendo.
4. **Repositório Git privado** e com um único dono: os alertas de `.gitignore`/`SECRET_KEY` deixam de ser pendência.
5. **Pacotes**: toda mudança passa por `flutter pub add <pkg> --dry-run` antes e `flutter clean` depois.

---

## 2. Métricas

| Métrica | 21/10 (início) | 22/10 | 09/11 (manhã) | **09/11 (agora)** |
|---------|---------------:|------:|--------------:|------------------:|
| Arquivos Dart (`frontend/lib`) | 25 | 32 | 35 | **35** |
| Linhas de código Dart (sem linhas em branco) | 2.757 | 5.328 | 6.237 | **6.692** |
| Arquivos Python (`app/` + `scripts/`) | 23 | 28 | 32 | **33** |
| Linhas de código Python (`app/` + `scripts/` + `main.py`) | 980 | 1.483 | 1.920 | **1.928** |
| Rotas da API | 28 | 36 | 39 | **39** |
| Testes automatizados do backend | 6 | 51 | 78 | **89** |
| Linhas de teste | 141 | 470 | 778 | **1.062** |
| Pacotes Flutter adicionados no período | — | — | — | `url_launcher`, `file_picker` |

### Cobertura dos requisitos do TCC

Legenda: ✅ atendido · 🟡 parcial · ❌ não iniciado · ⬆ mudou desde o checkpoint anterior

| Requisito | Situação | Observação |
|-----------|:-------:|------------|
| RF-ADM-01 Gerenciar usuários | ✅ | |
| RF-ADM-02 Perfis, categorias e parâmetros | 🟡 | "Parâmetros" ainda não definidos (limite e tipos de upload estão no `.env`, sem tela) |
| RF-ADM-03 Consultar projetos, produtos e estados | ✅ | |
| RF-GER-01 Login, logout e recuperação | 🟡 | Recuperação de senha só no backend, sem tela |
| RF-PRO-01 Professor cadastra/edita projetos | ✅ | Falta o professor responsável |
| RF-PRO-02 Aprovar, reprovar, solicitar ajustes | 🟡 | "Reprovar" não existe |
| RF-PRO-03 Editar ou arquivar publicações | 🟡 ⬆ | **Edição pela tela ✅**; arquivamento ❌ |
| RF-EST-01 Cadastro de estudantes | ✅ | |
| RF-EST-02 Produto vinculado a projeto e professor | 🟡 ⬆ | Projeto ✅; **upload pela tela ✅**; professor responsável ❌ |
| RF-EST-03 Editar rascunho/devolvida | ✅ ⬆ | Tela de edição com Salvar / Enviar |
| RF-EST-04 Acompanhar estado das submissões | ✅ | |
| RF-VIS-01 Consulta pública sem login | ✅ | |
| RF-VIS-02 Busca e filtros (categoria, projeto, tipo) | 🟡 | Filtro por projeto ❌ na tela (existe na API) |
| RF-VIS-03 Detalhes, links e download | ✅ ⬆ | Seção Arquivos com abrir/baixar |
| RN-01 Produto vinculado a projeto e responsável | 🟡 | Responsável ❌ |
| RN-02 Avaliação antes de publicar | ✅ | |
| RN-03 Só aprovados são públicos | ✅ | |
| RN-04 Devolvidos podem ser editados e reenviados | ✅ ⬆ | Agora também pela interface ("Refazer") |
| RN-05 Alteração relevante exige nova avaliação | 🟡 | Estudante só altera em rascunho/correção e precisa reenviar ✅; exceção do autor para professor/admin em aprovadas (registrar no texto) |
| RN-06 Arquivados saem da consulta pública | ❌ | |
| RN-07 Decisão acadêmica é do professor | ✅ | |
| RN-08 Arquivos só com autorização de divulgação | ✅ ⬆ | Declaração obrigatória no formulário |

**Resumo:** RF — **8 ✅, 6 🟡, 0 ❌** (antes 6/8/0) · RN — **5 ✅, 2 🟡, 1 ❌** (antes 4/2/2).

**Para manter o texto do TCC coeso com o sistema** (sem reescrever agora):
- RN-05 precisa da **exceção** decidida pelo autor (aprovação mantida quando professor/admin troca arquivos).
- RN-08 é atendida por **declaração do próprio usuário** (não há verificação documental).
- RNF-06 ganha os números reais: tipos aceitos e **20 MB** por arquivo.
- Continuam valendo os itens do checkpoint anterior: Flutter no lugar de React, classificação CNPq, confidencialidade do parecer.

---

## 3. Riscos e pendências técnicas

| Prioridade | Item | Situação |
|:---------:|------|---------|
| 🟠 Média | `frontend/test/widget_test.dart` é o teste padrão do contador | `flutter test` falha. Correção rápida. |
| 🟠 Média | Telas do Flutter sem testes automatizados | Toda a validação do front é manual (roteiros dos checkpoints). |
| 🟡 Baixa | A declaração da RN-08 não é gravada no banco | Hoje é só trava na tela; para auditoria, guardar quem declarou e quando. |
| 🟡 Baixa | Alterações em publicações aprovadas não ficam registradas | Com a exceção da RN-05, vale ter um histórico (quem alterou, quando). |
| 🟡 Baixa | Upload em lote: se um arquivo falhar, a publicação já foi salva | Os que falharam continuam na fila da tela para nova tentativa; aceitável. |
| 🟡 Baixa | Pasta `backend/uploads/` | Conferir se está fora do Git (arquivos binários incham o repositório). |
| 🟡 Baixa | Contagens da barra lateral do catálogo usam até 50 publicações carregadas | Mover para a API quando o acervo crescer. |

Arquivos removidos (ou de publicações excluídas) são apagados também do disco — verificado no código.

---

## 4. Roteiro de testes manuais desta etapa

Pré-requisitos: `pytest` → **89 passed**; uvicorn **dentro de `backend/`** com o venv ativo;
`flutter clean && flutter pub get && flutter run -d chrome` em `frontend/`.

### 4.1 Edição (Fase A)
- [ ] Estudante abre publicação devolvida → botão **Refazer** → vê "Último parecer do professor".
- [ ] **Salvar** mantém em correção; **Enviar para avaliação** pede confirmação e muda para submetido.
- [ ] Publicação submetida/aprovada do estudante **não** mostra Editar para ele.
- [ ] Professor edita publicação de outro autor → só "Salvar alterações".

### 4.2 Arquivos (Fases B e C)
- [x] Detalhe mostra a seção **Arquivos** com tipo e tamanho; "Abrir / baixar" funciona.
- [ ] Anexar vários arquivos de uma vez; aparecem como novos.
- [ ] Salvar sem marcar a declaração → erro; marcar → envia.
- [ ] Remover arquivo existente → aviso de pendência → some após salvar.
- [ ] Arquivo acima de 20 MB ou `.exe` → recusado.
- [ ] Professor troca arquivo de publicação **aprovada** → continua aprovada (RN-05).

---

## 5. Próximos passos sugeridos

Em ordem de valor para o TCC (cada item cabe numa etapa com commit próprio):

1. **Professor responsável pelo projeto** — fecha RN-01 e RF-EST-02 (as duas pendências que mais aparecem).
   Decidir antes: um ou vários professores por projeto; se **só o responsável** avalia as publicações do projeto
   (afeta RN-07 e a fila de revisão).
2. **Arquivamento** (RN-06, RF-PRO-03) — novo estado `arquivado`, sai do catálogo público, pode ser desarquivado.
   Pequeno e fecha um ❌.
3. **Reprovar** (RF-PRO-02) — estado final diferente de "devolver"; decidir se o estudante pode recomeçar.
4. **Filtro por projeto no catálogo** (RF-VIS-02) — a API já filtra; só falta a tela. Vitória rápida.
5. **Tela de recuperação de senha** (RF-GER-01) — o backend já tem a rota.
6. **Qualidade**: corrigir `widget_test.dart` e registrar a declaração da RN-08 / histórico de alterações.
