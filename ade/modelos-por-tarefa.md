# Modelos por tipo de tarefa

## 1. Para que serve

Diz qual modelo usar como worker do Orca em cada tipo de tarefa, e como se chega a essa escolha.

- **De onde vêm os dados:** export do Geppetto de 23/11/2026 (skill `geppetto-agentes`), com o histórico de 365 tarefas reais. O catálogo de preços e benchmarks está congelado nessa data. Você não precisa ter essa skill: os dados estão aqui.
- **Ajustes à mão:** os agentes do Codex (GPT) entraram depois, sem histórico. Em 15/12/2026 foram atualizados os modelos e o contexto do Codex, os custos e a ordem das categorias. Os preços de tabela foram conferidos nessa data.
- **Fonte de verdade:** este documento e a seção 3 da skill [`orquestrar-orca`](skills/orquestrar-orca/SKILL.md). Os dois precisam andar juntos.

## 2. A ficha de cada modelo e o cálculo

O Claude Opus 5.5 é o orquestrador (coordena os workers). Os outros são workers.

| Modelo | Comando Orca | Capacidade (1–5) | Benchmark (0–100) | Custo (1–5) | Velocidade | Contexto | US$/1M entrada / saída | Preço combinado (US$/1M) | Tarefa típica (US$) | Prompt longo (entrada/saída · combinado · tarefa típica) |
|---|---|---|---|---|---|---|---|---|---|---|
| GPT-6.3 Astra · high | `--agent codex --model gpt-6.3-astra --effort high` | 4,8* | 74* | 5 | slow | 272K | 8 / 40 | 14,40 | 24,00 | >272K: 16/60 · 24,80 · 42,00 |
| Claude Opus 5.5 · xhigh (orquestrador) | `--agent claude --model opus --effort xhigh` | 4,6 | 75 | 4 | moderate | 1000K | 4 / 20 | 7,20 | 12,00 | — |
| GPT-6.2 Sol · medium | `--agent codex --model gpt-6.2-sol --effort medium` | 4,3 | 72 | 3 | moderate | 500K | 2 / 10 | 3,60 | 6,00 | >272K: 4/15 · 6,20 · 10,50 |
| Claude Sonnet 5.5 · medium | `--agent claude --model sonnet --effort medium` | 4,1 | 73 | 3 | fast | 1000K | 2 / 10 | 3,60 | 6,00 | — |
| Gemini 4 Hydrogen · medium | `--agent antigravity --model gemini-4-hydrogen --effort medium` | 3,55 | 65 | 3 | fastest | 1049K | 1,50 / 7,50 | 2,70 | 4,50 | — |
| GPT-6.1 Terra · medium | `--agent codex --model gpt-6.1-terra --effort medium` | 3,5 | 65 | 2 | fast | 500K | 1 / 5 | 1,80 | 3,00 | — |
| Gemini 3.8 Flash · medium | `--agent antigravity --model gemini-3.8-flash-medium` | 3,2 | 58 | 3 | fast | 1049K | 1,50 / 7,50 (0,75 / 3,75 até 31/12/2026) | 2,70 | 4,50 | — |
| Claude Haiku 5.5 · xhigh | `--agent claude --model claude-haiku-5-5 --effort xhigh` | 2,6 | 56 | 1 | fastest | 1000K | 0,10 / 0,50 | 0,18 | 0,30 | >100K: 0,50/2,50 · 0,90 · 1,50 |
| GPT-6 Luna · medium | `--agent codex --model gpt-6-luna --effort medium` | 2,4 | 41 | 1 | fast* | 272K | 0,10 / 0,50 | 0,18 | 0,30 | — |

Velocidade, da maior para a menor: `fastest` > `fast` > `moderate` > `slow`.

### As contas

**Benchmark** (0 a 100):

```
0,40 × Terminal-Bench 4.1 + 0,35 × SWE-bench Pro + 0,25 × LiveBench 2.0
(ajustado pelo nível de raciocínio)
```

O export guarda **só a média final**, não a nota de cada bench. Por isso não há como refazer a conta de um modelo a partir deles. No GPT-6.2 Sol, as notas de SWE-bench Pro e LiveBench são herdadas do GPT-6.1 Sol até haver medição.

No GPT-6.3 Astra, capacidade e benchmark são **estimados** (`*`): Terminal-Bench 4.1 = 67,3% (OpenAI); SWE-bench Pro e LiveBench ainda sem medição; nota herdada do GPT-6.2 Astra.

**Preço combinado** (US$ por 1M de tokens). Perfil típico de agente: 80% entrada e 20% saída.

```
0,8 × entrada + 0,2 × saída
Astra: 0,8 × 8 + 0,2 × 40 = 6,40 + 8,00 = 14,40
```

**Custo de uma tarefa típica.** É um exemplo ilustrativo de tamanho: 1,5M tokens de entrada e 0,3M de saída. Uma tarefa real pode gastar bem mais ou bem menos.

```
1,5 × entrada + 0,3 × saída
Astra: 1,5 × 8 + 0,3 × 40 = 12,00 + 12,00 = 24,00
Sol:   1,5 × 2 + 0,3 × 10 =  3,00 +  3,00 =  6,00
```

A conta usa o preço de tabela.

**Prompt longo.** Worker de agente costuma passar de 100K tokens de prompt no meio da tarefa; para Haiku, Sol e Astra, a coluna de prompt longo é o custo realista. O limite é 100K no Haiku e 272K no Sol e no Astra. "—" significa sem faixa conhecida.

```
Haiku acima de 100K: 1,5 × 0,50 + 0,3 × 2,50 = 0,75 + 0,75 = 1,50
```

**Custo (1–5):** posição pelo preço oficial por token. 1 é o mais barato e 5 o mais caro: Haiku 1, Luna 1, Terra 2, Flash 3, Hydrogen 3, Sol 3, Sonnet 3, Opus 4, Astra 5. A cota da assinatura segue a mesma ordem.

### Forças e o que evitar

| Modelo | Forte em | Evitar em |
|---|---|---|
| GPT-6.3 Astra | `complex_impl`, `frontend`, `research`, `refactor`, `debugging*`, `review*`, `large_codebase*` | `small_change` |
| Claude Opus 5.5 | `complex_impl`, `refactor`, `debugging*`, `review*`, `large_codebase*` | `small_change` |
| GPT-6.2 Sol | `complex_impl`, `debugging`, `refactor*`, `tests*`, `review*`, `large_codebase*` | — |
| Claude Sonnet 5.5 | `complex_impl`, `small_change`, `docs`, `frontend`, `tests*`, `debugging*`, `review*`, `research*` | — |
| Gemini 4 Hydrogen | `complex_impl`, `small_change`, `tests`, `frontend`, `debugging*`, `docs*`, `research*`, `large_codebase*` | — |
| GPT-6.1 Terra | `frontend`, `small_change`, `docs`, `tests*`, `research*`, `complex_impl*` | — |
| Gemini 3.8 Flash | `complex_impl`, `small_change*`, `large_codebase*`, `research*`, `docs*` | — |
| Claude Haiku 5.5 | `small_change`, `docs*`, `research*` | `complex_impl`, `refactor`, `large_codebase` |
| GPT-6 Luna | `small_change`, `docs`, `research*`, `tests*` | `complex_impl`, `refactor`, `large_codebase` |

- O GPT-6 Luna evita `complex_impl` e `refactor`, como no catálogo, mais `large_codebase`. Esta última é decisão do orquestrador: tem a menor capacidade da tabela e 272K de contexto.
- `*` = força **estimada**, sem confirmação na documentação oficial do fornecedor.
- **Evitar** = o modelo não é usado naquela categoria.
- Categorias: `complex_impl` (implementação complexa), `small_change` (mudança pequena), `frontend` (tela), `tests` (testes), `debugging` (depuração), `refactor` (refatoração ampla), `review` (revisão), `research` (pesquisa), `docs` (documentação), `large_codebase` (análise de base grande).

### Avisos de preço

- O **Gemini 3.8 Flash** já está contado pelo preço de 2027 (US$ 1,50/7,50), porque este documento é compartilhado e o preço muda em 01/01/2027. Até 31/12/2026 é US$ 0,75/3,75.
- **Contexto no Codex:** 272K no Astra e no Luna, 500K no Sol e no Terra (o Astra pode ser configurado até 872K).

## 3. Como escolher (o algoritmo)

A base é a força na categoria, ajustada pelo histórico. No empate, vence o mais barato e depois o mais rápido.

1. Classifique a tarefa: categoria (uma das 10 da seção 4), dificuldade (baixa, média ou alta) e quanto contexto o agente vai precisar ler. A dificuldade vem da pontuação de 0 a 12 da seção 2 da skill [`orquestrar-orca`](skills/orquestrar-orca/SKILL.md): **0–3 baixa, 4–7 média, 8–12 alta**. "Dificuldade normal" = baixa ou média.
   - São seis critérios, de 0 a 2 pontos cada: arquivos alterados, camadas/módulos, design, incerteza, risco e contexto a ler.
   - Risco 2 vale no mínimo média. Revisão de código, revisão de segurança e depuração de causa desconhecida também.
2. Descarte quem tem a categoria em **Evitar** e quem não comporta o contexto necessário.
3. Prefira quem é **forte** na categoria; força confirmada vale mais que estimada (`*`).
4. O histórico só pesa com 5+ tarefas na categoria: menos de 70% sem retrabalho ou mais de 50% com ajuste rebaixam o agente; 80%+ sem retrabalho e até 25% com ajuste o promovem.
5. Empate: o mais barato e, depois, o mais rápido.
6. Tarefa crítica, ambígua ou de dificuldade **alta**: use o de maior capacidade entre os que servem, **exceto o agente de custo 5 (regra 7)**, mesmo que seja mais caro.
7. GPT-6.3 Astra (custo 5) é de **uso pontual**: fica no fim de toda lista e só entra quando o usuário pedir, ou numa tarefa crítica ou de dificuldade alta em que os fortes da categoria já falharam. Confira a cota do Codex antes. Decisão de 15/12/2026, depois que o Astra estourou a cota do Codex em 08/12/2026.
8. Tarefa que falhou num agente não volta para ele sem motivo novo: refaça em outro, com `--retry-of`.
9. Código e testes da mesma mudança ficam no mesmo worker. Paralelize só frentes independentes e, se puderem mexer nos mesmos arquivos, use worktrees separados (`--worktree new-child`) e valide a integração no fim.
10. Cada spec de worker é autocontida: contexto, escopo (e o que NÃO mexer), arquivos e símbolos, contrato exato entre workers paralelos, critérios de aceite com testes novos e existentes, e resumo final.

### Exemplo (a): refatoração de dificuldade normal → GPT-6.2 Sol · medium

1. Categoria `refactor`, dificuldade normal.
2. Saem o Claude Haiku e o GPT-6 Luna, que têm a categoria em **Evitar**.
3. O GPT-6.3 Astra tem força confirmada e capacidade 4,8*, mas é de uso pontual (regra 7). Vai para o fim da lista.
4. O Sol é forte (estimado) e tem capacidade 4,3. Fica em 1º.
5. Os outros são neutros na categoria e desempatam pelo custo: o Terra (custo 2) vem em 2º, antes do Hydrogen (custo 3).

### Exemplo (b): implementação complexa → Claude Sonnet 5.5 · medium

1. Categoria `complex_impl`, dificuldade normal. Saem o Claude Haiku e o GPT-6 Luna.
2. O Sonnet é forte e tem 58 tarefas, com 91% sem retrabalho e 7% com ajuste. A amostra pesa e **promove** o modelo. Fica em 1º.
3. O Gemini 3.8 Flash é forte, tem custo 3 como o Sonnet e preço combinado menor (2,70 contra 3,60), mas tem 6 tarefas com só 67% sem retrabalho. Isso é menos de 70%, com 5 tarefas ou mais: ele **cai** para o fim da lista.
4. O Gemini 4 Hydrogen tem só 4 tarefas, com 50% sem retrabalho. Com menos de 5 tarefas o histórico **não pesa**: ele não cai por isso.

Para os modelos Claude, prefira o Claude Code quando o Orca listar o agente
`claude`. Se o Claude Code estiver indisponível, tente o mesmo modelo e esforço
pelo Cursor, desde que estejam disponíveis no catálogo da conta:

- Sonnet 5.5: `--agent cursor --model claude-sonnet-5-5 --effort medium`
- Haiku 5.5: `--agent cursor --model claude-haiku-5-5 --effort xhigh`
- Opus 5.5: `--agent cursor --model claude-opus-5-5 --effort xhigh`

Nesse caso, o uso segue o plano e a cota do Cursor. Se o Cursor também estiver
indisponível para o modelo escolhido, siga para a próxima opção da matriz.

## 4. Quem usar em cada categoria

### Resumo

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

### Ordem completa

Ordem para dificuldade normal: força na categoria, ajustada pelo histórico; no empate, o mais barato e depois o mais rápido; o agente de custo 5 fica sempre no fim. Só entram agentes ativos.

#### `complex_impl`: implementação complexa

1. **Claude Sonnet 5.5 · medium** (forte · 58 tarefas, 91% sem retrabalho, 7% com ajuste): `--agent claude --model sonnet --effort medium`
2. **Gemini 4 Hydrogen · medium** (forte · 4 tarefas, 50% sem retrabalho, 25% com ajuste · amostra pequena, não pesa): `--agent antigravity --model gemini-4-hydrogen --effort medium`
3. **GPT-6.2 Sol · medium** (forte · sem histórico): `--agent codex --model gpt-6.2-sol --effort medium`
4. **GPT-6.1 Terra · medium** (forte (estimado) · sem histórico): `--agent codex --model gpt-6.1-terra --effort medium`
5. **Gemini 3.8 Flash · medium** (forte · 6 tarefas, 67% sem retrabalho): `--agent antigravity --model gemini-3.8-flash-medium`
6. **GPT-6.3 Astra · high** (forte · sem histórico · **uso pontual**): `--agent codex --model gpt-6.3-astra --effort high`
- Evitar: Claude Haiku 5.5 · xhigh, GPT-6 Luna · medium

#### `small_change`: mudança pequena/mecânica

1. **Claude Haiku 5.5 · xhigh** (forte · 18 tarefas, 100% sem retrabalho): `--agent claude --model claude-haiku-5-5 --effort xhigh`
2. **GPT-6 Luna · medium** (forte · sem histórico): `--agent codex --model gpt-6-luna --effort medium`
3. **Gemini 4 Hydrogen · medium** (forte · 7 tarefas, 100% sem retrabalho): `--agent antigravity --model gemini-4-hydrogen --effort medium`
4. **Claude Sonnet 5.5 · medium** (forte · 38 tarefas, 100% sem retrabalho): `--agent claude --model sonnet --effort medium`
5. **GPT-6.1 Terra · medium** (forte · sem histórico): `--agent codex --model gpt-6.1-terra --effort medium`
6. **Gemini 3.8 Flash · medium** (forte (estimado) · 11 tarefas, 100% sem retrabalho, 18% com ajuste): `--agent antigravity --model gemini-3.8-flash-medium`
7. **GPT-6.2 Sol · medium** (neutro · sem histórico): `--agent codex --model gpt-6.2-sol --effort medium`
- Evitar: GPT-6.3 Astra · high

#### `frontend`: frontend/UI

1. **Gemini 4 Hydrogen · medium** (forte · 42 tarefas, 95% sem retrabalho, 5% com ajuste): `--agent antigravity --model gemini-4-hydrogen --effort medium`
2. **Claude Sonnet 5.5 · medium** (forte · 33 tarefas, 97% sem retrabalho, 3% com ajuste): `--agent claude --model sonnet --effort medium`
3. **GPT-6.1 Terra · medium** (forte · sem histórico): `--agent codex --model gpt-6.1-terra --effort medium`
4. **Claude Haiku 5.5 · xhigh** (neutro · sem histórico): `--agent claude --model claude-haiku-5-5 --effort xhigh`
5. **GPT-6 Luna · medium** (neutro · sem histórico): `--agent codex --model gpt-6-luna --effort medium`
6. **Gemini 3.8 Flash · medium** (neutro · 1 tarefa, 100% sem retrabalho · amostra pequena, não pesa): `--agent antigravity --model gemini-3.8-flash-medium`
7. **GPT-6.2 Sol · medium** (neutro · sem histórico): `--agent codex --model gpt-6.2-sol --effort medium`
8. **GPT-6.3 Astra · high** (forte · sem histórico · **uso pontual**): `--agent codex --model gpt-6.3-astra --effort high`

#### `tests`: testes

1. **Gemini 4 Hydrogen · medium** (forte · 5 tarefas, 80% sem retrabalho): `--agent antigravity --model gemini-4-hydrogen --effort medium`
2. **Claude Sonnet 5.5 · medium** (forte (estimado) · 21 tarefas, 100% sem retrabalho): `--agent claude --model sonnet --effort medium`
3. **GPT-6 Luna · medium** (forte (estimado) · sem histórico): `--agent codex --model gpt-6-luna --effort medium`
4. **GPT-6.1 Terra · medium** (forte (estimado) · sem histórico): `--agent codex --model gpt-6.1-terra --effort medium`
5. **GPT-6.2 Sol · medium** (forte (estimado) · sem histórico): `--agent codex --model gpt-6.2-sol --effort medium`
6. **Claude Haiku 5.5 · xhigh** (neutro · sem histórico): `--agent claude --model claude-haiku-5-5 --effort xhigh`
7. **Gemini 3.8 Flash · medium** (neutro · 2 tarefas, 50% sem retrabalho · amostra pequena, não pesa): `--agent antigravity --model gemini-3.8-flash-medium`
8. **GPT-6.3 Astra · high** (neutro · sem histórico · **uso pontual**): `--agent codex --model gpt-6.3-astra --effort high`

#### `debugging`: depuração

1. **Claude Sonnet 5.5 · medium** (forte (estimado) · 29 tarefas, 93% sem retrabalho): `--agent claude --model sonnet --effort medium`
2. **GPT-6.2 Sol · medium** (forte · sem histórico): `--agent codex --model gpt-6.2-sol --effort medium`
3. **Gemini 4 Hydrogen · medium** (forte (estimado) · 4 tarefas, 100% sem retrabalho · amostra pequena, não pesa): `--agent antigravity --model gemini-4-hydrogen --effort medium`
4. **Claude Haiku 5.5 · xhigh** (neutro · sem histórico): `--agent claude --model claude-haiku-5-5 --effort xhigh`
5. **GPT-6 Luna · medium** (neutro · sem histórico): `--agent codex --model gpt-6-luna --effort medium`
6. **GPT-6.1 Terra · medium** (neutro · sem histórico): `--agent codex --model gpt-6.1-terra --effort medium`
7. **Gemini 3.8 Flash · medium** (neutro · 1 tarefa, 100% sem retrabalho · amostra pequena, não pesa): `--agent antigravity --model gemini-3.8-flash-medium`
8. **GPT-6.3 Astra · high** (forte (estimado) · sem histórico · **uso pontual**): `--agent codex --model gpt-6.3-astra --effort high`

#### `refactor`: refatoração ampla

1. **GPT-6.2 Sol · medium** (forte (estimado) · sem histórico): `--agent codex --model gpt-6.2-sol --effort medium`
2. **GPT-6.1 Terra · medium** (neutro · sem histórico): `--agent codex --model gpt-6.1-terra --effort medium`
3. **Gemini 4 Hydrogen · medium** (neutro · 2 tarefas, 100% sem retrabalho · amostra pequena, não pesa): `--agent antigravity --model gemini-4-hydrogen --effort medium`
4. **Gemini 3.8 Flash · medium** (neutro · sem histórico): `--agent antigravity --model gemini-3.8-flash-medium`
5. **Claude Sonnet 5.5 · medium** (neutro · 2 tarefas, 100% sem retrabalho · amostra pequena, não pesa): `--agent claude --model sonnet --effort medium`
6. **GPT-6.3 Astra · high** (forte · sem histórico · **uso pontual**): `--agent codex --model gpt-6.3-astra --effort high`
- Evitar: Claude Haiku 5.5 · xhigh, GPT-6 Luna · medium

#### `review`: revisão

1. **Claude Sonnet 5.5 · medium** (forte (estimado) · 8 tarefas, 100% sem retrabalho): `--agent claude --model sonnet --effort medium`
2. **GPT-6.2 Sol · medium** (forte (estimado) · sem histórico): `--agent codex --model gpt-6.2-sol --effort medium`
3. **Claude Haiku 5.5 · xhigh** (neutro · sem histórico): `--agent claude --model claude-haiku-5-5 --effort xhigh`
4. **GPT-6 Luna · medium** (neutro · sem histórico): `--agent codex --model gpt-6-luna --effort medium`
5. **GPT-6.1 Terra · medium** (neutro · sem histórico): `--agent codex --model gpt-6.1-terra --effort medium`
6. **Gemini 4 Hydrogen · medium** (neutro · 2 tarefas, 100% sem retrabalho · amostra pequena, não pesa): `--agent antigravity --model gemini-4-hydrogen --effort medium`
7. **Gemini 3.8 Flash · medium** (neutro · 1 tarefa, 100% sem retrabalho · amostra pequena, não pesa): `--agent antigravity --model gemini-3.8-flash-medium`
8. **GPT-6.3 Astra · high** (forte (estimado) · sem histórico · **uso pontual**): `--agent codex --model gpt-6.3-astra --effort high`

#### `research`: pesquisa

1. **Gemini 4 Hydrogen · medium** (forte (estimado) · 22 tarefas, 100% sem retrabalho): `--agent antigravity --model gemini-4-hydrogen --effort medium`
2. **Claude Sonnet 5.5 · medium** (forte (estimado) · 11 tarefas, 100% sem retrabalho): `--agent claude --model sonnet --effort medium`
3. **Claude Haiku 5.5 · xhigh** (forte (estimado) · 1 tarefa, 100% sem retrabalho · amostra pequena, não pesa): `--agent claude --model claude-haiku-5-5 --effort xhigh`
4. **GPT-6 Luna · medium** (forte (estimado) · sem histórico): `--agent codex --model gpt-6-luna --effort medium`
5. **GPT-6.1 Terra · medium** (forte (estimado) · sem histórico): `--agent codex --model gpt-6.1-terra --effort medium`
6. **Gemini 3.8 Flash · medium** (forte (estimado) · 3 tarefas, 100% sem retrabalho · amostra pequena, não pesa): `--agent antigravity --model gemini-3.8-flash-medium`
7. **GPT-6.2 Sol · medium** (neutro · sem histórico): `--agent codex --model gpt-6.2-sol --effort medium`
8. **GPT-6.3 Astra · high** (forte · sem histórico · **uso pontual**): `--agent codex --model gpt-6.3-astra --effort high`

#### `docs`: documentação

1. **Claude Sonnet 5.5 · medium** (forte · 13 tarefas, 85% sem retrabalho): `--agent claude --model sonnet --effort medium`
2. **GPT-6 Luna · medium** (forte · sem histórico): `--agent codex --model gpt-6-luna --effort medium`
3. **GPT-6.1 Terra · medium** (forte · sem histórico): `--agent codex --model gpt-6.1-terra --effort medium`
4. **Gemini 3.8 Flash · medium** (forte (estimado) · 15 tarefas, 93% sem retrabalho, 7% com ajuste): `--agent antigravity --model gemini-3.8-flash-medium`
5. **Claude Haiku 5.5 · xhigh** (forte (estimado) · 1 tarefa, 100% sem retrabalho · amostra pequena, não pesa): `--agent claude --model claude-haiku-5-5 --effort xhigh`
6. **Gemini 4 Hydrogen · medium** (forte (estimado) · 4 tarefas, 100% sem retrabalho · amostra pequena, não pesa): `--agent antigravity --model gemini-4-hydrogen --effort medium`
7. **GPT-6.2 Sol · medium** (neutro · sem histórico): `--agent codex --model gpt-6.2-sol --effort medium`
8. **GPT-6.3 Astra · high** (neutro · sem histórico · **uso pontual**): `--agent codex --model gpt-6.3-astra --effort high`

#### `large_codebase`: análise de base grande

1. **Gemini 4 Hydrogen · medium** (forte (estimado) · sem histórico): `--agent antigravity --model gemini-4-hydrogen --effort medium`
2. **Gemini 3.8 Flash · medium** (forte (estimado) · sem histórico): `--agent antigravity --model gemini-3.8-flash-medium`
3. **GPT-6.2 Sol · medium** (forte (estimado) · sem histórico): `--agent codex --model gpt-6.2-sol --effort medium`
4. **GPT-6.1 Terra · medium** (neutro · sem histórico): `--agent codex --model gpt-6.1-terra --effort medium`
5. **Claude Sonnet 5.5 · medium** (neutro · sem histórico): `--agent claude --model sonnet --effort medium`
6. **GPT-6.3 Astra · high** (forte (estimado) · sem histórico · **uso pontual**): `--agent codex --model gpt-6.3-astra --effort high`
- Evitar: Claude Haiku 5.5 · xhigh, GPT-6 Luna · medium

## 5. Histórico

O histórico vem do Geppetto e não se atualiza sozinho.

- **Claude Sonnet 5.5 · medium:** 213 tarefas no histórico. Melhor em implementação complexa (58, 91%), mudança pequena/mecânica (38, 100%).
- **Gemini 4 Hydrogen · medium:** 92 tarefas no histórico. Melhor em frontend/UI (42, 95%), pesquisa (22, 100%). Atenção em implementação complexa (4, 50%): amostra pequena.
- **Gemini 3.8 Flash · medium:** 40 tarefas no histórico. Melhor em documentação (15, 93%), mudança pequena/mecânica (11, 100%). Rebaixado em implementação complexa (6, 67%).
- **Claude Haiku 5.5 · xhigh:** 20 tarefas no histórico. Melhor em mudança pequena/mecânica (18, 100%).
- Sem histórico ainda (a ordem usa só as forças do catálogo): GPT-6.3 Astra · high, GPT-6.2 Sol · medium, GPT-6.1 Terra · medium, GPT-6 Luna · medium.

Os 4 modelos GPT ainda não têm nenhuma tarefa. A posição deles vem só do catálogo.

## 6. Como manter

Ao trocar ou adicionar um modelo:

1. Edite juntos este documento e a seção 3 da skill [`orquestrar-orca`](skills/orquestrar-orca/SKILL.md) (tabela por categoria, flags e regras).
2. Confira os IDs com `orca agent installed`.
3. Quem mantém a skill local `geppetto-agentes` atualiza ela também.
