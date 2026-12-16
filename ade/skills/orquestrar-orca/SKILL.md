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
orquestração. Os workers permitidos são `cursor` e `codex`. Passe sempre
`--agent` explicitamente. Uma entrada na lista de agentes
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

| Categoria | 1ª escolha | 2ª escolha |
|---|---|---|
| `complex_impl` | Cursor · Composer 2.5 | Codex · GPT-6.2 Sol |
| `small_change` | Cursor · Composer 2.5 | Codex · GPT-6 Luna |
| `frontend` | Cursor · Composer 2.5 | Codex · GPT-6.1 Terra |
| `tests` | Cursor · Composer 2.5 | Codex · GPT-6 Luna |
| `debugging` | Cursor · Composer 2.5 | Codex · GPT-6.2 Sol |
| `refactor` | Cursor · Composer 2.5 | Codex · GPT-6.2 Sol |
| `review` | Cursor · Composer 2.5 | Codex · GPT-6.2 Sol |
| `research` | Cursor · Composer 2.5 | Codex · GPT-6.1 Terra |
| `docs` | Cursor · Composer 2.5 | Codex · GPT-6 Luna |
| `large_codebase` | Cursor · Composer 2.5 | Codex · GPT-6.2 Sol |

| Modelo | Flags para `worker-start`, após confirmar no catálogo do host |
|---|---|
| GPT-6.2 Sol | `--agent codex --model gpt-6.2-sol --effort medium` |
| GPT-6.1 Terra | `--agent codex --model gpt-6.1-terra --effort medium` |
| GPT-6 Luna | `--agent codex --model gpt-6-luna --effort medium` |
| Composer 2.5 | `--agent cursor --model <ID da variante padrão sem Fast no catálogo do Cursor>` |

Confirme o modelo no host do worker com `cursor-agent models`, `codex debug models` ou o seletor do Orca. Se o Composer padrão estiver indisponível ou sem cota, passe à escolha do Codex. Se nenhuma escolha estiver disponível, informe o bloqueio. Use um modelo fora da tabela somente por pedido explícito, dentro de Cursor ou Codex.

- Comece com o Composer padrão nos casos da tabela. Confira a cota antes de despachar no Codex.
- Reserve Sol para trabalho complexo ou crítico, ou para quando Luna ou Terra já falharam por capacidade. Comece em `medium` e suba para `high` só se a dificuldade justificar o custo. Em contexto extenso, confirme que o modelo comporta os arquivos que a tarefa exige.
- Se a etapa pedir uma revisão independente, escolha um agente diferente do que implementou.
- Revisão de código, revisão de segurança e depuração de causa desconhecida: no mínimo **média**.

## 4. Escalada

Se o worker falhar ou entregar errado, confira o estado do despacho e siga o guia de recuperação do Orca. Quando a tentativa estiver encerrada e puder ser repetida, use `--retry-of` na mesma tarefa com o próximo agente da lista. Repita no mesmo agente somente se a causa da falha tiver mudado.

## 5. Spec do worker

Curta e autocontida: objetivo · arquivos/símbolos · o que **não** mexer · critério de aceite (testes novos + existentes) · resposta final em 4 tópicos: Alterado / Decisões / Verificações / Pendências.

Ao despachar, registre `tarefa → categoria → pontos → faixa → agente → modelo → esforço`.

Revisão: leia o resumo e `git diff --stat`; abra o diff completo só nos arquivos de risco.
