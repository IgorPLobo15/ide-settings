<#
.SYNOPSIS
  Liga as skills deste repositório em todos os agentes (Claude Code, Codex, Antigravity CLI, Cursor) no Windows.

.DESCRIPTION
  Versão Windows do install.sh. Uma cópia só: cada agente recebe uma junction (link de pasta)
  para a pasta da skill aqui no repo, então editar o SKILL.md e dar `git pull` já atualiza todos.
  Junctions não precisam de administrador nem do Modo de Desenvolvedor.

  As skills `orchestration` e `orca-cli` do Orca mandam o agente re-executar comandos
  com permissões elevadas (fora do sandbox) quando algo falha. Depois de instalar, este
  script troca essas instruções por "informe o erro, pare e pergunte ao usuário".
  Rode -PatchOrca de novo depois de `npx skills update` ou de atualizar o Orca.

.EXAMPLE
  .\ade\install.ps1              # liga as skills de ade\skills\
.EXAMPLE
  .\ade\install.ps1 -Orca        # também instala a skill `orchestration` do Orca (via npx)
.EXAMPLE
  .\ade\install.ps1 -Unlink      # remove os links criados por este script
.EXAMPLE
  .\ade\install.ps1 -PatchOrca   # só reaplica a correção de segurança nas skills do Orca
#>
[CmdletBinding()]
param(
  [switch]$Orca,
  [switch]$Unlink,
  [switch]$PatchOrca
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$RepoSkills = (Resolve-Path (Join-Path $PSScriptRoot 'skills')).Path

# Pastas globais de skills de cada agente.
$Targets = @(
  (Join-Path $HOME '.agents\skills'),  # Cursor (e outros que seguem o padrão .agents)
  (Join-Path $HOME '.claude\skills'),  # Claude Code (o Cursor também lê)
  (Join-Path $HOME '.codex\skills'),   # Codex CLI
  (Join-Path $HOME '.gemini\skills')   # Antigravity CLI (agy) e Gemini CLI
)

# Agentes para a skill `orchestration` do Orca (ids do `npx skills add -a`).
$OrcaAgents = @('claude-code', 'codex', 'antigravity', 'cursor')

$Utf8NoBom = New-Object System.Text.UTF8Encoding($false)

function Get-LinkTarget([string]$Path) {
  $item = Get-Item -LiteralPath $Path -Force -ErrorAction SilentlyContinue
  if (-not $item -or -not $item.LinkType) { return $null }
  $t = if ($item.PSObject.Properties['LinkTarget'] -and $item.LinkTarget) { $item.LinkTarget } else { @($item.Target)[0] }
  if (-not $t) { return $null }
  if (-not [System.IO.Path]::IsPathRooted($t)) { $t = Join-Path (Split-Path $Path -Parent) $t }
  return [System.IO.Path]::GetFullPath($t).TrimEnd('\')
}

# Caminho real de uma pasta, seguindo junctions/links (inclusive nas pastas acima dela).
function Resolve-RealPath([string]$Path) {
  $full = [System.IO.Path]::GetFullPath($Path).TrimEnd('\')
  $parts = $full.Split('\')
  $cur = $parts[0]
  for ($i = 1; $i -lt $parts.Length; $i++) {
    $cur = "$cur\$($parts[$i])"
    for ($n = 0; $n -lt 40; $n++) {
      $t = Get-LinkTarget $cur
      if (-not $t) { break }
      $cur = $t
    }
  }
  return $cur
}

# Remove um link de pasta sem tocar no conteúdo do destino.
function Remove-DirLink([string]$Path) {
  $item = Get-Item -LiteralPath $Path -Force
  if (-not $item.LinkType) { throw "$Path não é um link" }
  if ($item -is [System.IO.DirectoryInfo]) { [System.IO.Directory]::Delete($Path, $false) }
  else { [System.IO.File]::Delete($Path) }
}

# Remove das skills do Orca as instruções de escalar permissões por conta própria.
function Invoke-PatchOrca {
  $seen = @{}
  foreach ($target in $Targets) {
    foreach ($name in @('orchestration', 'orca-cli')) {
      $dir = Join-Path $target $name
      $file = Join-Path $dir 'SKILL.md'
      if (-not (Test-Path -LiteralPath $file -PathType Leaf)) { continue }
      $real = Join-Path (Resolve-RealPath $dir) 'SKILL.md'
      $key = $real.ToLowerInvariant()
      if ($seen.ContainsKey($key)) { continue }
      $seen[$key] = $true

      $text = [System.IO.File]::ReadAllText($real)
      $nl = if ($text.Contains("`r`n")) { "`r`n" } else { "`n" }
      $fix1 = "On Windows, if a sandboxed shell reports the Orca executable as not recognized or access${nl}denied, report the exact error and stop. Never request escalated permissions on your own;${nl}ask the user how to proceed."
      $fix2 = "your sandbox blocked the connection: report it and stop. Never re-run it with escalated${nl}permissions on your own; ask the user first. Also"
      $new = [regex]::Replace($text,
        'Exception:\s+on\s+Windows,\s+when.*?with\s+escalated\s+permissions\s+before\s+giving\s+up\.',
        { param($m) $fix1 }, 'Singleline')
      $new = [regex]::Replace($new,
        'your\s+sandbox\s+blocked\s+the\s+connection:\s+re-run\s+it\s+with\s+escalated\s+permissions,\s+and',
        { param($m) $fix2 }, 'Singleline')
      if ($new -ne $text) { [System.IO.File]::WriteAllText($real, $new, $Utf8NoBom) }

      if ([regex]::IsMatch($new, '(?<!Never )re-run\s+(?:that\s+command|it)\b[^.]*?with\s+escalated', 'IgnoreCase, Singleline')) {
        Write-Warning "ATENÇÃO   $real ainda manda escalar permissões (o texto do Orca mudou; revise à mão)"
      } else {
        Write-Host "corrigido $real"
      }
    }
  }
}

if ($PatchOrca) {
  Invoke-PatchOrca
  exit 0
}

$skills = @(Get-ChildItem -LiteralPath $RepoSkills -Directory |
  Where-Object { Test-Path -LiteralPath (Join-Path $_.FullName 'SKILL.md') -PathType Leaf } |
  ForEach-Object { $_.Name })

if ($skills.Count -eq 0) {
  Write-Error "Nenhuma skill encontrada em $RepoSkills"
  exit 1
}

foreach ($target in $Targets) {
  foreach ($name in $skills) {
    $link = Join-Path $target $name
    $src = Join-Path $RepoSkills $name

    if ($Unlink) {
      $t = Get-LinkTarget $link
      if ($t -and ($t -ieq $src)) {
        Remove-DirLink $link
        Write-Host "removido  $link"
      }
      continue
    }

    New-Item -ItemType Directory -Path $target -Force | Out-Null
    $existing = Get-Item -LiteralPath $link -Force -ErrorAction SilentlyContinue
    if ($existing) {
      if (-not $existing.LinkType) {
        Write-Host "pulado    $link (já existe uma pasta de verdade aí; não vou sobrescrever)"
        continue
      }
      Remove-DirLink $link
    }
    New-Item -ItemType Junction -Path $link -Target $src | Out-Null
    Write-Host "ligado    $link -> $src"
  }
}

if (-not $Unlink -and $Orca) {
  $npx = Get-Command npx.cmd, npx -ErrorAction SilentlyContinue | Select-Object -First 1
  if (-not $npx) {
    Write-Error 'npx não encontrado: instale o Node.js para instalar a skill do Orca.'
    exit 1
  }
  foreach ($agent in $OrcaAgents) {
    Write-Host "Orca orchestration -> $agent"
    & $npx.Source --yes skills add stablyai/orca --skill orchestration -g -a $agent -y
    if ($LASTEXITCODE -ne 0) { Write-Error "npx skills add falhou para $agent"; exit 1 }
  }
  Invoke-PatchOrca
}
