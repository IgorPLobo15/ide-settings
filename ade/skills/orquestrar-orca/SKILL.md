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

Para o primeiro despacho ao Cursor em um workspace, confirme que o usuário já
aprovou a confiança no Cursor CLI para o caminho exato do worker, na máquina e
no perfil que o executarão. Um clone ou worktree em outro caminho pode precisar
da própria aprovação. Se faltar, peça que o usuário abra `cursor-agent` (ou
`agent`) em um terminal interativo nessa pasta e decida no prompt do Cursor.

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
| `complex_impl` | Codex · GPT-6.2 Sol | Cursor · Gemini 4 Neon Medium | Cursor · Composer 2.5 |
| `small_change` | Cursor · Composer 2.5 | Codex · GPT-6 Luna | Codex · GPT-6.1 Terra |
| `frontend` | Cursor · Gemini 4 Neon Medium | Cursor · Composer 2.5 | Codex · GPT-6.1 Terra |
| `tests` | Cursor · Composer 2.5 | Codex · GPT-6 Luna | Cursor · Gemini 4 Neon Medium |
| `debugging` | Cursor · Gemini 4 Neon Medium | Cursor · Claude Opus 5.5 High | Codex · GPT-6.2 Sol |
| `refactor` | Cursor · Gemini 4 Neon Medium | Cursor · Claude Opus 5.5 High | Codex · GPT-6.2 Sol |
| `review` | Cursor · Claude Opus 5.5 Medium | Cursor · Gemini 4 Neon Medium | Codex · GPT-6.2 Sol |
| `research` | Cursor · Gemini 4 Neon Medium | Codex · GPT-6.1 Terra | Cursor · Composer 2.5 |
| `docs` | Cursor · Composer 2.5 | Codex · GPT-6 Luna | Codex · GPT-6.1 Terra |
| `large_codebase` | Cursor · Gemini 4 Neon Medium | Codex · GPT-6.2 Sol | Cursor · Claude Opus 5.5 High |

| Modelo | Flags para `worker-start`, após confirmar no catálogo do host |
|---|---|
| GPT-6.2 Sol | `--agent codex --model gpt-6.2-sol --effort medium` |
| GPT-6.1 Terra | `--agent codex --model gpt-6.1-terra --effort medium` |
| GPT-6 Luna | `--agent codex --model gpt-6-luna --effort medium` |
| GPT-6.3 Astra | `--agent codex --model gpt-6.3-astra --effort high` |
| Composer 2.5 | `--agent cursor --model <ID da variante padrão sem Fast no catálogo do Cursor>` |
| Gemini 4 Neon Medium | `--agent cursor --model <ID de Neon Medium no catálogo do Cursor>` |
| Claude Opus 5.5 Medium / High | `--agent cursor --model <ID de Opus Medium ou High no catálogo do Cursor>` |

Confirme o modelo e o esforço no host do worker com `cursor-agent models`, `codex debug models` ou o seletor do Orca. Use o ID da variante quando o catálogo a expuser separadamente. Quando o catálogo expuser um ID base e esforço separado, confirme a combinação antes de passar `--effort`. Se um modelo estiver indisponível ou sem cota, tente a próxima opção. Se o Cursor estiver indisponível, avance para a primeira opção do Codex. Se nenhuma escolha estiver disponível, informe o bloqueio.

- Dificuldade baixa ou média → siga a ordem da categoria com os esforços da tabela.
- Dificuldade alta ou tarefa crítica → mantenha a ordem e considere Neon High, Opus High ou Sol High quando o ganho justificar o custo e a variante estiver disponível. Para tarefas cuja opção do Codex é Luna ou Terra, considere Sol se a complexidade exigir. Em contexto extenso, confirme que o modelo comporta os arquivos que a tarefa exige.
- Reserve Astra para pedido explícito ou tarefa alta/crítica em que as opções adequadas já falharam. Confira a cota antes de despachar no Codex.
- Se a etapa pedir uma revisão independente, escolha um agente diferente do que implementou.
- Revisão de código, revisão de segurança e depuração de causa desconhecida: no mínimo **média**.

O CursorBench 4.1 marcou 57,7% para Neon Medium, 50,0% para Opus Medium e 50,5% para Sol Medium. São resultados agregados. [CursorBench 4.1](https://cursor.com/cursorbench)

## 4. Escalada

Se o worker falhar ou entregar errado, confira o estado do despacho e siga o guia de recuperação do Orca. Quando a tentativa estiver encerrada e puder ser repetida, use `--retry-of` na mesma tarefa com o próximo agente da lista. Repita no mesmo agente somente se a causa da falha tiver mudado.

Se o Cursor retornar `Workspace Trust Required`, a tarefa foi bloqueada antes
da entrega. Informe o caminho do erro e aguarde a aprovação interativa do
usuário. Após a confirmação e o encerramento da tentativa anterior, repita a
mesma tarefa com `--retry-of`, preservando host, workspace e modelo. Em testes
do Cursor, reporte o bloqueio caso a pasta continue sem aprovação.

## 5. Spec do worker

Curta e autocontida: objetivo · arquivos/símbolos · o que **não** mexer · critério de aceite (testes novos + existentes) · resposta final em 4 tópicos: Alterado / Decisões / Verificações / Pendências.

Ao despachar, registre `tarefa → categoria → pontos → faixa → agente → modelo → esforço`.

Revisão: leia o resumo e `git diff --stat`; abra o diff completo só nos arquivos de risco.
