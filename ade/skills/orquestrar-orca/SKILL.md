---
name: orquestrar-orca
description: "Orquestração no Orca: use quando o usuário pedir para você orquestrar ou coordenar uma demanda com workers (orca orchestration worker-start). Calcula a complexidade de cada tarefa e escolhe o agente pela categoria da tarefa, pela dificuldade e pelo custo."
---

# Orquestrar no Orca

Você é o **orquestrador**: divide a demanda, despacha workers com `orca orchestration worker-start` e revisa as entregas. Não implementa.

Tudo o que você precisa para escolher agentes está aqui. **Não leia** a documentação inteira do projeto: para planejar, abra só os arquivos que a demanda toca.

## Antes de despachar

Carregue a skill oficial `orchestration` e leia `orca skills get orchestration --full`
antes de criar Runs, tarefas ou workers. Use a CLI do Orca da sessão.

Confira `orca agent installed --json` no ambiente da tarefa e confira os IDs de modelo
com `orca agent models --agent <id> --json`.

Para os modelos Claude, prefira o Claude Code quando o Orca listar o agente
`claude`. Se o Claude Code estiver indisponível, tente o mesmo modelo e esforço
pelo Cursor, desde que estejam disponíveis no catálogo da conta:

- Sonnet 5.5: `--agent cursor --model claude-sonnet-5-5 --effort medium`
- Haiku 5.5: `--agent cursor --model claude-haiku-5-5 --effort xhigh`
- Opus 5.5: `--agent cursor --model claude-opus-5-5 --effort xhigh`

Nesse caso, o uso segue o plano e a cota do Cursor. Se uma opção continuar
indisponível após essa checagem, siga para a próxima da matriz. Se nenhuma opção
estiver disponível, informe isso antes de despachar.

O documento de apoio do ADE fica em `../../modelos-por-tarefa.md`, relativo à pasta
desta skill.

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

## 3. Escolha o agente

Escolha pela **categoria + dificuldade**. As 10 categorias: `complex_impl` (implementação complexa), `small_change` (mudança pequena), `frontend` (tela), `tests` (testes), `debugging` (depuração), `refactor` (refatoração ampla), `review` (revisão), `research` (pesquisa), `docs` (documentação) e `large_codebase` (base grande).

| Categoria | 1ª escolha | 2ª escolha | 3ª escolha | Evitar |
|---|---|---|---|---|
| `complex_impl` | Claude Sonnet 5.5 | Gemini 4 Hydrogen | GPT-6.2 Sol | Claude Haiku, GPT-6 Luna |
| `small_change` | Claude Haiku 5.5 | GPT-6 Luna | Gemini 4 Hydrogen | GPT-6.3 Astra |
| `frontend` | Gemini 4 Hydrogen | Claude Sonnet 5.5 | GPT-6.1 Terra | — |
| `tests` | Gemini 4 Hydrogen | Claude Sonnet 5.5 | GPT-6 Luna | — |
| `debugging` | Claude Sonnet 5.5 | GPT-6.2 Sol | Gemini 4 Hydrogen | — |
| `refactor` | GPT-6.2 Sol | GPT-6.1 Terra | Gemini 4 Hydrogen | Claude Haiku, GPT-6 Luna |
| `review` | Claude Sonnet 5.5 | GPT-6.2 Sol | Claude Haiku 5.5 | — |
| `research` | Gemini 4 Hydrogen | Claude Sonnet 5.5 | Claude Haiku 5.5 | — |
| `docs` | Claude Sonnet 5.5 | GPT-6 Luna | GPT-6.1 Terra | — |
| `large_codebase` | Gemini 4 Hydrogen | Gemini 3.8 Flash | GPT-6.2 Sol | Claude Haiku, GPT-6 Luna |

O GPT-6.3 Astra fica no fim de toda lista: uso pontual (regra 7).

| Modelo | Capacidade | Forte em (`*` = estimado) | Flags do Orca |
|---|---|---|---|
| GPT-6.3 Astra · high | 4,8* | `complex_impl`, `frontend`, `research`, `refactor`, `debugging*`, `review*`, `large_codebase*` | `--agent codex --model gpt-6.3-astra --effort high` |
| GPT-6.2 Sol · medium | 4,3 | `complex_impl`, `debugging`, `refactor*`, `tests*`, `review*`, `large_codebase*` | `--agent codex --model gpt-6.2-sol --effort medium` |
| Claude Sonnet 5.5 · medium | 4,1 | `complex_impl`, `small_change`, `docs`, `frontend`, `tests*`, `debugging*`, `review*`, `research*` | `--agent claude --model sonnet --effort medium` |
| Gemini 4 Hydrogen · medium | 3,55 | `complex_impl`, `small_change`, `tests`, `frontend`, `debugging*`, `docs*`, `research*`, `large_codebase*` | `--agent antigravity --model gemini-4-hydrogen --effort medium` |
| GPT-6.1 Terra · medium | 3,5 | `frontend`, `small_change`, `docs`, `tests*`, `research*`, `complex_impl*` | `--agent codex --model gpt-6.1-terra --effort medium` |
| Gemini 3.8 Flash · medium | 3,2 | `complex_impl`, `small_change*`, `large_codebase*`, `research*`, `docs*` | `--agent antigravity --model gemini-3.8-flash-medium` |
| Claude Haiku 5.5 · xhigh | 2,6 | `small_change`, `docs*`, `research*` | `--agent claude --model claude-haiku-5-5 --effort xhigh` |
| GPT-6 Luna · medium | 2,4 | `small_change`, `docs`, `research*`, `tests*` | `--agent codex --model gpt-6-luna --effort medium` |

Regras:
- Dificuldade baixa ou média → a 1ª da categoria.
- Dificuldade alta ou tarefa crítica → o de maior capacidade entre os fortes na categoria, exceto o GPT-6.3 Astra.
- GPT-6.3 Astra (custo 5): uso pontual, só a pedido do usuário ou depois que os fortes da categoria falharam numa tarefa crítica ou alta. Confira a cota.
- Empate → o mais barato e, depois, o mais rápido.
- Revisão de código, revisão de segurança e depuração de causa desconhecida: no mínimo **média**.

Cálculo completo e ordem inteira de cada categoria: `ade/modelos-por-tarefa.md` no repositório ide-settings.

## 4. Escalada

Worker falhou ou entregou errado: refaça com o próximo da lista da categoria, ou com o de maior capacidade se a falha foi por dificuldade, sempre com `--retry-of` e nunca no mesmo agente sem motivo novo. Não use o seu próprio modelo como worker, a não ser que as opções da categoria já tenham falhado.

## 5. Spec do worker

Curta e autocontida: objetivo · arquivos/símbolos · o que **não** mexer · critério de aceite (testes novos + existentes) · resposta final em 4 tópicos: Alterado / Decisões / Verificações / Pendências.

Ao despachar, escreva uma linha por tarefa: `tarefa → categoria → pontos → faixa → agente`.

Revisão: leia o resumo e `git diff --stat`; abra o diff completo só nos arquivos de risco.
