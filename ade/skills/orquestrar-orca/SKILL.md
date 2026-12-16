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

Confira `orca agent installed --json` no ambiente da tarefa. O Codex coordena a
orquestração. A lista de workers permitidos é `antigravity` (Gemini), `cursor`
e `codex`. Passe sempre `--agent` explicitamente. Uma entrada na lista de agentes
instalados ainda depende de o agente conseguir iniciar e receber a tarefa.

Use o modelo padrão configurado em cada agente. Quando o usuário pedir um modelo
específico, confirme seu ID e nível de esforço no catálogo do agente antes de
passar `--model` e `--effort`. Se a CLI não expuser o catálogo, confirme pelo
seletor de modelos do Orca ou informe que o ID não pôde ser verificado.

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

| Categoria | 1ª escolha | 2ª escolha | 3ª escolha |
|---|---|---|---|
| `complex_impl` | Codex | Cursor | Gemini |
| `small_change` | Cursor | Gemini | Codex |
| `frontend` | Gemini | Cursor | Codex |
| `tests` | Gemini | Cursor | Codex |
| `debugging` | Codex | Cursor | Gemini |
| `refactor` | Codex | Cursor | Gemini |
| `review` | Codex | Cursor | Gemini |
| `research` | Gemini | Cursor | Codex |
| `docs` | Cursor | Gemini | Codex |
| `large_codebase` | Gemini | Codex | Cursor |

Regras:
- Dificuldade baixa ou média → siga a ordem da categoria.
- Dificuldade alta ou tarefa crítica → priorize Codex em implementação, depuração, refatoração e revisão. Nas demais categorias, siga a ordem da tabela.
- Se a etapa pedir uma revisão independente, escolha um agente diferente do que implementou.
- Se um agente estiver indisponível, passe ao próximo da categoria. Se os três estiverem indisponíveis, informe o bloqueio.
- Revisão de código, revisão de segurança e depuração de causa desconhecida: no mínimo **média**.

## 4. Escalada

Se o worker falhar ou entregar errado, confira o estado do despacho e siga o guia de recuperação do Orca. Quando a tentativa estiver encerrada e puder ser repetida, use `--retry-of` na mesma tarefa com o próximo agente da lista. Repita no mesmo agente somente se a causa da falha tiver mudado.

## 5. Spec do worker

Curta e autocontida: objetivo · arquivos/símbolos · o que **não** mexer · critério de aceite (testes novos + existentes) · resposta final em 4 tópicos: Alterado / Decisões / Verificações / Pendências.

Ao despachar, escreva uma linha por tarefa: `tarefa → categoria → pontos → faixa → agente`.

Revisão: leia o resumo e `git diff --stat`; abra o diff completo só nos arquivos de risco.
