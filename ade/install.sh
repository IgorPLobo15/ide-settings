#!/usr/bin/env bash
# Liga as skills deste repositório em todos os agentes (Claude Code, Codex, Antigravity CLI, Cursor).
#
# Uma cópia só: cada agente recebe um link simbólico para a pasta da skill aqui no repo,
# então editar o SKILL.md e dar `git pull` já atualiza todos.
#
# Uso:
#   ./ade/install.sh            # liga as skills de ade/skills/
#   ./ade/install.sh --orca     # também instala a skill `orchestration` do Orca (via npx)
#   ./ade/install.sh --unlink   # remove os links criados por este script
#   ./ade/install.sh --patch-orca  # só reaplica a correção de segurança nas skills do Orca
#
# As skills `orchestration` e `orca-cli` do Orca mandam o agente re-executar comandos
# com permissões elevadas (fora do sandbox) quando algo falha. Depois de instalar, este
# script troca essas instruções por "informe o erro, pare e pergunte ao usuário".
# Rode `--patch-orca` de novo depois de `npx skills update` ou de atualizar o Orca.

set -euo pipefail

REPO_SKILLS="$(cd "$(dirname "${BASH_SOURCE[0]}")/skills" && pwd)"

# Pastas globais de skills de cada agente.
TARGETS=(
  "$HOME/.agents/skills"   # Cursor (e outros que seguem o padrão .agents)
  "$HOME/.claude/skills"   # Claude Code (o Cursor também lê)
  "$HOME/.codex/skills"    # Codex CLI
  "$HOME/.gemini/skills"   # Antigravity CLI (agy) e Gemini CLI
)

# Agentes para a skill `orchestration` do Orca (ids do `npx skills add -a`).
ORCA_AGENTS=(claude-code codex antigravity cursor)

mode="link"
with_orca=0
for arg in "$@"; do
  case "$arg" in
    --unlink) mode="unlink" ;;
    --orca) with_orca=1 ;;
    --patch-orca) mode="patch" ;;
    -h|--help) sed -n '2,17p' "$0"; exit 0 ;;
    *) echo "Opção desconhecida: $arg" >&2; exit 1 ;;
  esac
done

# Remove das skills do Orca as instruções de escalar permissões por conta própria.
# Edita o arquivo real (segue links) para não trocar um link simbólico por uma cópia.
patch_orca() {
  local seen="" file real target name
  for target in "${TARGETS[@]}"; do
    for name in orchestration orca-cli; do
      file="$target/$name/SKILL.md"
      [ -f "$file" ] || continue
      real="$(perl -MCwd -e 'print Cwd::abs_path(shift)' "$file")"
      case "$seen" in *"|$real|"*) continue ;; esac
      seen="$seen|$real|"
      perl -0pi -e '
        s/Exception:\s+on\s+Windows,\s+when.*?with\s+escalated\s+permissions\s+before\s+giving\s+up\./On Windows, if a sandboxed shell reports the Orca executable as not recognized or access\ndenied, report the exact error and stop. Never request escalated permissions on your own;\nask the user how to proceed./s;
        s/your\s+sandbox\s+blocked\s+the\s+connection:\s+re-run\s+it\s+with\s+escalated\s+permissions,\s+and/your sandbox blocked the connection: report it and stop. Never re-run it with escalated\npermissions on your own; ask the user first. Also/s;
      ' "$real"
      if perl -0ne 'exit(/(?<!Never )re-run\s+(?:that\s+command|it)\b[^.]*?with\s+escalated/i ? 0 : 1)' "$real"; then
        echo "ATENÇÃO   $real ainda manda escalar permissões (o texto do Orca mudou; revise à mão)" >&2
      else
        echo "corrigido $real"
      fi
    done
  done
}

if [ "$mode" = "patch" ]; then
  patch_orca
  exit 0
fi

skills=()
for dir in "$REPO_SKILLS"/*/; do
  [ -f "$dir/SKILL.md" ] && skills+=("$(basename "$dir")")
done

if [ ${#skills[@]} -eq 0 ]; then
  echo "Nenhuma skill encontrada em $REPO_SKILLS" >&2
  exit 1
fi

for target in "${TARGETS[@]}"; do
  for name in "${skills[@]}"; do
    link="$target/$name"
    if [ "$mode" = "unlink" ]; then
      if [ -L "$link" ] && [ "$(readlink "$link")" = "$REPO_SKILLS/$name" ]; then
        rm "$link"
        echo "removido  $link"
      fi
      continue
    fi
    mkdir -p "$target"
    if [ -e "$link" ] && [ ! -L "$link" ]; then
      echo "pulado    $link (já existe uma pasta de verdade aí; não vou sobrescrever)"
      continue
    fi
    ln -sfn "$REPO_SKILLS/$name" "$link"
    echo "ligado    $link -> $REPO_SKILLS/$name"
  done
done

if [ "$mode" = "link" ] && [ "$with_orca" -eq 1 ]; then
  if ! command -v npx >/dev/null 2>&1; then
    echo "npx não encontrado: instale o Node.js para instalar a skill do Orca." >&2
    exit 1
  fi
  for agent in "${ORCA_AGENTS[@]}"; do
    echo "Orca orchestration -> $agent"
    npx --yes skills add stablyai/orca --skill orchestration -g -a "$agent" -y
  done
  patch_orca
fi
