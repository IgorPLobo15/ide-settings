# ADE — ambiente de desenvolvimento com agentes

Skills no formato `SKILL.md` (padrão aberto de Agent Skills), compartilhadas entre Claude Code, Codex, Antigravity CLI e Cursor.

| Skill | Para quê |
|---|---|
| [`orquestrar-orca`](skills/orquestrar-orca/SKILL.md) | Orquestrar uma demanda no Orca: calcula a complexidade de cada tarefa e escolhe o agente pela categoria da tarefa, pela dificuldade e pelo custo |

| Documento | Para quê |
|---|---|
| [`modelos-por-tarefa.md`](modelos-por-tarefa.md) | Histórico de benchmarks, custos e escolhas por tarefa |

## Instalar

```bash
cd ~/Herd/ide-settings
./ade/install.sh --orca
```

- Sem `--orca`, só liga as skills deste repo.
- Com `--orca`, também instala a skill `orchestration` do Orca, que ensina os comandos `orca orchestration` ao orquestrador. Precisa do Node.js (`npx`).
- `--unlink` remove os links criados pelo script.
- `--patch-orca` só reaplica a correção de segurança nas skills do Orca (veja abaixo).

### Windows

No PowerShell, na pasta do repositório:

```powershell
powershell -ExecutionPolicy Bypass -File .\ade\install.ps1 -Orca
```

- As opções são as mesmas: `-Orca`, `-Unlink` e `-PatchOrca`.
- No lugar de links simbólicos, o script cria *junctions* (links de pasta), que não pedem administrador nem Modo de Desenvolvedor.
- As pastas são as mesmas, dentro de `%USERPROFILE%` (`.agents\skills`, `.claude\skills`, `.codex\skills`, `.gemini\skills`).

### Correção de segurança nas skills do Orca

As skills `orchestration` e `orca-cli` do Orca, como vêm do upstream, mandam o agente re-executar comandos **com permissões elevadas (fora do sandbox)** quando algo falha. Por isso o skills.sh marca a `orchestration` como risco alto (Gen) e crítico (Snyk).

Com `--orca`, o script instala a skill e já troca essas instruções por "informe o erro, pare e pergunte ao usuário", em todas as pastas de agentes. Ele edita o arquivo real, então os links simbólicos continuam links.

Depois de `npx skills update` ou de atualizar o Orca, a instrução original volta. Rode de novo:

```bash
./ade/install.sh --patch-orca                                    # macOS/Linux
powershell -ExecutionPolicy Bypass -File .\ade\install.ps1 -PatchOrca  # Windows
```

Se aparecer `ATENÇÃO … ainda manda escalar permissões`, o texto do Orca mudou e a correção precisa ser revista à mão. O guia que o binário imprime (`orca skills get …`) não é alterado: mantenha os agentes pedindo aprovação ao usar o Orca.

O script não copia nada: cria um link simbólico de cada skill de `ade/skills/` em cada pasta abaixo. Skill nova = uma pasta nova em `ade/skills/<nome>/SKILL.md` e rodar o script de novo. Para atualizar, edite o `SKILL.md` aqui (ou dê `git pull`) e todos os agentes já enxergam a mudança.

| Agente | Pasta global | Como chamar a skill |
|---|---|---|
| Claude Code | `~/.claude/skills/` | `/orquestrar-orca` |
| Codex | `~/.codex/skills/` | `$orquestrar-orca` ou `/skills` |
| Antigravity CLI (`agy`) | `~/.gemini/skills/` | `/orquestrar-orca` |
| Cursor | `~/.agents/skills/` (também lê `~/.claude/skills/`) | `/orquestrar-orca` |

## Usar no Orca

A skill vai no agente que você abre como **orquestrador** no Orca, não nos workers. Os workers recebem só a spec que o orquestrador escreve.

No começo da conversa com o orquestrador:

```text
/orquestrar-orca Implementar o filtro por data na listagem de processos.
```

Chamar pelo nome garante que a skill seja carregada. Escrever "você vai orquestrar esta demanda" também costuma funcionar, mas aí depende do modelo decidir carregá-la.

O orquestrador precisa das duas skills:

- `orchestration` (do Orca): **como** despachar (comandos, tarefas, mensagens).
- `orquestrar-orca` (daqui): **para quem** despachar (categoria, complexidade e escolha do agente).

Abra o Codex como orquestrador. Os workers deste setup são Cursor e Codex. A skill escolhe o modelo por categoria e dificuldade. Quando a escolha for Gemini 4 Neon, ele roda pelo Cursor.

## Não faça

- Não importe o `SKILL.md` com `@` no `CLAUDE.md`/`AGENTS.md` do projeto: o `@` carrega o arquivo em toda sessão, inclusive nas dos workers. Como skill, ele só entra no contexto quando é chamado.

## Ajustar a escolha de agentes

A seção 3 do [`SKILL.md`](skills/orquestrar-orca/SKILL.md) define a ordem de despacho por categoria e dificuldade. Confira os IDs disponíveis no ambiente com `orca agent installed --json`.
