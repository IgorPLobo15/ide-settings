# ADE — ambiente de desenvolvimento com agentes

Skills no formato `SKILL.md` (padrão aberto de Agent Skills), compartilhadas entre Claude Code, Codex, Antigravity CLI e Cursor.

| Skill | Para quê |
|---|---|
| [`orquestrar-orca`](skills/orquestrar-orca/SKILL.md) | Orquestrar uma demanda no Orca: calcula a complexidade de cada tarefa e escolhe o agente pela categoria da tarefa, pela dificuldade e pelo custo |

| Documento | Para quê |
|---|---|
| [`modelos-por-tarefa.md`](modelos-por-tarefa.md) | Histórico de benchmarks, custos e escolhas por tarefa |

## Instalar

Na raiz do clone, use o instalador do seu sistema. Por padrão, ele vincula as skills deste repositório. Para instalar também a skill oficial `orchestration`, use a opção `--orca` ou `-Orca`. Essa etapa usa o `npx` do Node.js.

### Linux

```bash
bash ./ade/install-linux.sh
# Se a skill oficial do Orca estiver faltando
bash ./ade/install-linux.sh --orca
```

### macOS

```bash
bash ./ade/install-macos.sh
# Se a skill oficial do Orca estiver faltando
bash ./ade/install-macos.sh --orca
```

Os dois arquivos usam o instalador compartilhado `ade/install.sh` e aceitam `--unlink` para remover os links criados e `--patch-orca` para reaplicar a correção descrita abaixo. A etapa de correção usa Perl.

### Windows

Abra `ade/install-windows.cmd` pelo Explorer ou rode da raiz do repositório em um CMD aberto:

```cmd
.\ade\install-windows.cmd
```

O arquivo mantém a janela aberta para você ler o resultado. Para chamar o PowerShell diretamente, por exemplo em automação:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\ade\install.ps1
```

- Os dois arquivos aceitam `-Orca`, `-Unlink` e `-PatchOrca`.
- No lugar de links simbólicos, o script cria *junctions* (links de pasta), que não pedem administrador nem Modo de Desenvolvedor.
- As pastas são as mesmas, dentro de `%USERPROFILE%` (`.agents\skills`, `.claude\skills`, `.codex\skills`, `.gemini\skills`).

### Correção de segurança nas skills do Orca

As skills `orchestration` e `orca-cli` do Orca, como vêm do upstream, mandam o agente re-executar comandos **com permissões elevadas (fora do sandbox)** quando algo falha. Por isso o skills.sh marca a `orchestration` como risco alto (Gen) e crítico (Snyk).

Com `--orca`, o script instala a skill e já troca essas instruções por "informe o erro, pare e pergunte ao usuário", em todas as pastas de agentes. Ele edita o arquivo real, então os links simbólicos continuam links.

Depois de `npx skills update` ou de atualizar o Orca, a instrução original volta. Rode de novo:

- Linux — `bash ./ade/install-linux.sh --patch-orca`
- macOS — `bash ./ade/install-macos.sh --patch-orca`
- Windows — `.\ade\install-windows.cmd -PatchOrca`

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

### Primeiro uso do Cursor em um workspace

Antes do primeiro despacho, abra um terminal comum na pasta exata em que o
worker será iniciado e digite o comando manualmente. Use a mesma máquina e o
mesmo perfil local que o Orca usará para executar o Cursor. Por exemplo, no
PowerShell:

```powershell
Set-Location -LiteralPath 'C:\caminho\do\workspace'
cursor-agent
```

Se o seu instalador expõe o comando como `agent`, use esse nome. No Linux ou no
macOS, entre na pasta com `cd` e execute o mesmo comando. Confirme a confiança
no prompt do Cursor somente se você confia no conteúdo da pasta. Depois de
entrar na sessão, feche-a e volte ao Orca. Em outro computador, perfil ou
caminho de clone ou worktree, verifique a aprovação novamente.

Se aparecer `Workspace Trust Required`, use o caminho em `workspacePath` no
erro do Orca para fazer a aprovação. O bloqueio acontece antes de o worker
receber a tarefa, inclusive ao selecionar Gemini pelo Cursor. Depois de
aprovar e de o despacho anterior constar como encerrado, o coordenador pode
repetir a mesma tarefa usando `--retry-of` com o mesmo workspace, agente e
modelo. O fluxo mantém a confirmação interativa do Cursor e dispensa flags de
aprovação automática.

## Não faça

- Não importe o `SKILL.md` com `@` no `CLAUDE.md`/`AGENTS.md` do projeto: o `@` carrega o arquivo em toda sessão, inclusive nas dos workers. Como skill, ele só entra no contexto quando é chamado.

## Ajustar a escolha de agentes

A seção 3 do [`SKILL.md`](skills/orquestrar-orca/SKILL.md) define a ordem de despacho por categoria e dificuldade. Confira os IDs disponíveis no ambiente com `orca agent installed --json`.
