# ide-settings

Minhas configurações de IDE (editor e terminal) e de ADE (agentes de IA que desenvolvem comigo).

| Pasta | O que tem | Como usar |
|---|---|---|
| [`ide/vscode/`](ide/vscode/) | `settings.json` do VS Code (e forks: Antigravity, Cursor) por stack | [ide/README.md](ide/README.md) |
| [`shell/`](shell/) | Aliases de terminal: git, Laravel e atalhos gerais | [shell/README.md](shell/README.md) |
| [`ade/`](ade/) | Skills compartilhadas entre Claude Code, Codex, Antigravity e Cursor, e os [modelos por tipo de tarefa](ade/modelos-por-tarefa.md) | [ade/README.md](ade/README.md) |

## Começo rápido

```bash
git clone https://github.com/guilherme-fortuna/ide-settings.git ~/Herd/ide-settings
cd ~/Herd/ide-settings
./ade/install.sh --orca   # liga as skills nos agentes e instala a skill do Orca
```

As configurações do VS Code e os aliases são copiados à mão para o lugar certo: veja o README de cada pasta.
