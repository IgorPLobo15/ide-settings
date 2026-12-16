---
name: orquestrar-orca
description: "Orquestra demandas com workers no Orca. Use quando o usuário pedir para coordenar tarefas ou despachar workers. Classifica cada tarefa e escolhe o agente, o modelo e o esforço pela categoria, dificuldade e custo."
---

# Orquestrar no Orca

Você é o **orquestrador**: divide a demanda, despacha workers com `orca orchestration worker-start` e revisa as entregas. Não implementa.

Para planejar, leia os arquivos que a demanda toca e use a tabela abaixo para escolher o agente e o modelo.

## Antes de despachar

Carregue a skill oficial `orchestration` e leia `orca skills get orchestration --full`
antes de criar Runs, tarefas ou workers. Use a CLI do Orca da sessão.

Confira `orca agent installed --json` no ambiente da tarefa. O Codex coordena a
orquestração. A lista de workers permitidos é `antigravity` (Gemini), `cursor`
e `codex`. Passe sempre `--agent` explicitamente. Uma entrada na lista de agentes
instalados ainda depende de o agente conseguir iniciar e receber a tarefa.

## 1. Divida

Tarefas coesas: código e testes da mesma mudança no mesmo worker. Paralelize só frentes independentes; se puderem tocar os mesmos arquivos, use `--worktree new-child` e valide a integração no fim.

## 2. Calcule a complexidade de cada tarefa

Some os pontos de cada critério:

| Critério | 0 | 1 | 2 |
|---|---|---|---|
| Arquivos alterados | 1–2 | 3–5 | 6+ |
| Camadas/módulos | 1 | 2 | 3+ (ex.: banco + API + UI) |
| Design | segue padrão existente | decisões locais | contrato ou arquitetura nova |
| Incerteza | solução conhecida | precisa investigar | causa desconhecida |
| Risco | local e reversível | muda comportamento visível | dados, auth, segurança ou API pública |
| Contexto a ler | trechos | um módulo | base grande |

**0–3 = baixa · 4–7 = média · 8–12 = alta.** Risco 2 → no mínimo média. Na dúvida entre duas faixas, fique com a **menor**: falhar e subir custa menos que começar no topo.

## 3. Escolha o agente e o modelo

Escolha pela **categoria + dificuldade**. As 10 categorias: `complex_impl` (implementação complexa), `small_change` (mudança pequena), `frontend` (tela), `tests` (testes), `debugging` (depuração), `refactor` (refatoração ampla), `review` (revisão), `research` (pesquisa), `docs` (documentação) e `large_codebase` (base grande).

| Categoria | 1ª escolha | 2ª escolha | 3ª escolha |
|---|---|---|---|
| `complex_impl` | Codex · GPT-6.2 Sol | Cursor · Composer 2.5 | Gemini 4 Hydrogen |
| `small_change` | Cursor · Composer 2.5 | Gemini 3.8 Flash | Codex · GPT-6 Luna |
| `frontend` | Gemini 4 Hydrogen | Cursor · Composer 2.5 | Codex · GPT-6.1 Terra |
| `tests` | Gemini 4 Hydrogen | Cursor · Composer 2.5 | Codex · GPT-6 Luna |
| `debugging` | Cursor · Gemini 4 Neon Medium | Cursor · Claude Opus 5.5 High | Antigravity · Gemini 4 Hydrogen High |
| `refactor` | Cursor · Gemini 4 Neon Medium | Cursor · Claude Opus 5.5 High | Antigravity · Gemini 4 Hydrogen High |
| `review` | Cursor · Claude Opus 5.5 High | Cursor · Gemini 4 Neon Medium | Antigravity · Gemini 4 Hydrogen High |
| `research` | Gemini 4 Hydrogen | Cursor · Composer 2.5 | Codex · GPT-6.1 Terra |
| `docs` | Cursor · Composer 2.5 | Gemini 3.8 Flash | Codex · GPT-6 Luna |
| `large_codebase` | Gemini 4 Hydrogen | Codex · GPT-6.2 Sol | Cursor · Composer 2.5 |

| Modelo | Flags para `worker-start`, após confirmar no catálogo do host |
|---|---|
| GPT-6.2 Sol | `--agent codex --model gpt-6.2-sol --effort medium` |
| GPT-6.1 Terra | `--agent codex --model gpt-6.1-terra --effort medium` |
| GPT-6 Luna | `--agent codex --model gpt-6-luna --effort medium` |
| GPT-6.3 Astra | `--agent codex --model gpt-6.3-astra --effort high` |
| Gemini 4 Hydrogen | `--agent antigravity --model gemini-4-hydrogen-medium` |
| Gemini 4 Hydrogen High | `--agent antigravity --model gemini-4-hydrogen-high` |
| Gemini 3.8 Flash | `--agent antigravity --model gemini-3.8-flash-medium` |
| Composer 2.5 | `--agent cursor --model <ID da variante padrão sem Fast no catálogo do Cursor>` |
| Gemini 4 Neon Medium | `--agent cursor --model <ID de Gemini 4 Neon Medium no catálogo do Cursor>` |
| Claude Opus 5.5 High | `--agent cursor --model <ID de Claude Opus 5.5 High no catálogo do Cursor>` |

Valide o modelo e o esforço no host do worker com `codex debug models`, `agy models`, `cursor-agent models` ou o seletor do Orca. Em Antigravity, o nível já está no ID dos modelos acima. Se o Flash estiver indisponível, tente Hydrogen no mesmo agente. Para outros modelos indisponíveis, siga para a próxima escolha confirmada.

Em `debugging`, `refactor` e `review`, deixe o Codex na coordenação. Se o Cursor estiver indisponível, vá direto ao Antigravity. Use o ID da variante de esforço do Cursor quando o catálogo a listar separadamente. Se o catálogo expuser um ID base e esforço separado, passe `--effort` somente depois de confirmar que a combinação é aceita. Para tarefas difíceis, prefira Neon High ou Opus Extra High quando houver cota e a variante estiver disponível. Se nenhuma opção dessas três categorias for confirmada, informe o bloqueio antes de recorrer a outro modelo.

Referência de desempenho geral, em dezembro de 2026. O Sol Medium fez 50,5% e o Sol Max, 57,3%. Neon Medium fez 57,7% e Neon High, 63,7%. Opus High fez 54,5% e Opus Extra High, 56,7%. Esses resultados são agregados e os modelos do Cursor podem consumir mais créditos por tarefa. [CursorBench 4.1](https://cursor.com/cursorbench)

- Dificuldade baixa ou média → use a ordem da categoria com os esforços da tabela.
- Dificuldade alta ou tarefa crítica → mantenha a ordem e use `high` com Sol ou o ID `gemini-4-hydrogen-high` com Hydrogen quando disponíveis. Se a escolha seria Luna ou Flash, prefira Sol ou Hydrogen, respectivamente. Em contexto extenso, confirme que o modelo comporta os arquivos que a tarefa exige.
- Reserve Astra para pedido explícito ou para tarefa alta/crítica em que as opções adequadas já falharam. Confira a cota do Codex antes.
- Se a etapa pedir uma revisão independente, escolha um agente diferente do que implementou.
- Nas demais categorias, quando nenhum modelo da tabela puder ser confirmado, use o padrão de um agente disponível e informe o fallback antes do despacho. Se o usuário exigiu um modelo específico, confirme o ID e o esforço ou informe o bloqueio. Se nenhum agente puder iniciar, informe o bloqueio.
- Revisão de código, revisão de segurança e depuração de causa desconhecida: no mínimo **média**.

## 4. Escalada

Se o worker falhar ou entregar errado, confira o estado do despacho e siga o guia de recuperação do Orca. Quando a tentativa estiver encerrada e puder ser repetida, use `--retry-of` na mesma tarefa com o próximo agente da lista. Repita no mesmo agente somente se a causa da falha tiver mudado.

## 5. Spec do worker

Curta e autocontida: objetivo · arquivos/símbolos · o que **não** mexer · critério de aceite (testes novos + existentes) · resposta final em 4 tópicos: Alterado / Decisões / Verificações / Pendências.

Ao despachar, registre `tarefa → categoria → pontos → faixa → agente → modelo → esforço`.

Revisão: leia o resumo e `git diff --stat`; abra o diff completo só nos arquivos de risco.
