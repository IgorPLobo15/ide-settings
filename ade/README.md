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

Abra o Codex como orquestrador. Os workers deste setup são Gemini via Antigravity, Cursor e Codex.

## Não faça

- Não importe o `SKILL.md` com `@` no `CLAUDE.md`/`AGENTS.md` do projeto: o `@` carrega o arquivo em toda sessão, inclusive nas dos workers. Como skill, ele só entra no contexto quando é chamado.

## Ajustar a escolha de agentes

A seção 3 do [`SKILL.md`](skills/orquestrar-orca/SKILL.md) define a ordem de despacho por categoria e dificuldade. Confira os IDs disponíveis no ambiente com `orca agent installed --json`.

## Recriar os projetos da CGE no Orca para Windows

1. Instale e abra o Orca. Clone os repositórios com sua conta de trabalho na estrutura abaixo. Use `-Projetos` se o diretório pai for diferente de `Documentos\Projetos`.

   | Projeto | Clones relativos ao diretório de projetos | Base habitual |
   |---|---|---|
   | IRIS | `IRIS\iris-api` e `IRIS\web` | `origin/homolog` |
   | SISPAC | `SISPAC\api` e `SISPAC\web` | `origin/homolog` |
   | PCM | `pcm` | `origin/desenv` |

2. Na raiz deste repositório, instale a skill e registre os projetos.

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\ade\install.ps1
   powershell -ExecutionPolicy Bypass -File .\ade\configurar-orca.ps1
   ```

   O segundo script pode ser repetido. Ele cadastra os clones e as pastas de projeto, configura a base padrão dos clones e busca a referência remota necessária se ela estiver ausente. Se o Orca estiver em outro local, passe `-OrcaCli` com o caminho da CLI.

3. No Orca, abra **Configurações do projeto → Repositórios e pastas** de IRIS e SISPAC. Em **Adicionar → Adicionar repositório ou pasta do disco**, selecione os dois clones da tabela, um de cada vez. Se o cartão do clone já estiver presente, pule a inclusão. Em cada membro, deixe `origin` como remoto e preencha `homolog` em **Branch base**. Esses vínculos e bases de membro são configurados na interface. Para o PCM, o cadastro feito pelo script já é suficiente.
4. Em **Orquestração** no Orca, confirme que a skill oficial está atualizada. Abra o Codex na raiz de um novo workspace e use `$orquestrar-orca` seguido da demanda. Em **Novo espaço de trabalho → Repositórios**, use a base habitual ou selecione `main` nos membros afetados por uma hotfix. Após o primeiro merge da hotfix, mantenha a branch até concluir a integração em `homolog`.

Configure a autenticação Git e o ambiente de desenvolvimento em cada PC. Para back e front, teste primeiro os comandos de cada clone, a URL local da API e as portas no workspace. Automatize os comandos verificados com um hook local ou `orca.yaml` no repositório de trabalho. Mantenha os valores de `.env` e as credenciais no ambiente local.

Confira a versão da linguagem na branch do workspace antes de instalar dependências. A API do IRIS e o PCM podem exigir versões de PHP diferentes. A API do SISPAC declara a versão no próprio `composer.json`. Para o front do IRIS, use a versão de Node indicada em `.nvmrc` e ajuste o endereço local de execução e o proxy para a API do workspace. Para o front do SISPAC, confira o script `start` do `package.json` ao preparar o ambiente Windows.
