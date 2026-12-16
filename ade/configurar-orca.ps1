[CmdletBinding()]
param(
  [string]$Projetos = (Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'Projetos'),
  [string]$OrcaCli = (Join-Path $env:LOCALAPPDATA 'Programs\orca\resources\bin\orca.exe')
)

$ErrorActionPreference = 'Stop'
$Projetos = (Resolve-Path -LiteralPath $Projetos).Path
$OrcaCli = (Resolve-Path -LiteralPath $OrcaCli).Path

function Invoke-Orca {
  $output = & $OrcaCli @args --environment local --json
  if ($LASTEXITCODE -ne 0) { throw "Orca retornou erro: $($output -join ' ')" }
  $response = $output | ConvertFrom-Json
  if (-not $response.ok) { throw "Orca retornou erro: $($output -join ' ')" }
  $response.result
}

$bases = [ordered]@{
  'IRIS\iris-api' = 'homolog'
  'IRIS\web' = 'homolog'
  'SISPAC\api' = 'homolog'
  'SISPAC\web' = 'homolog'
  'pcm' = 'desenv'
}

foreach ($repo in $bases.Keys) {
  $path = Join-Path $Projetos $repo
  if (-not (Test-Path -LiteralPath (Join-Path $path '.git'))) { throw "Clone ausente: $path" }
  $branch = $bases[$repo]
  & git -C $path show-ref --verify --quiet "refs/remotes/origin/$branch"
  if ($LASTEXITCODE -ne 0) {
    $currentRefspecs = @(& git -C $path config --get-all remote.origin.fetch)
    $refspec = "+refs/heads/$($branch):refs/remotes/origin/$branch"
    if ($currentRefspecs -notcontains $refspec -and $currentRefspecs -notcontains '+refs/heads/*:refs/remotes/origin/*') {
      & git -C $path remote set-branches --add origin $branch
      if ($LASTEXITCODE -ne 0) { throw "Falha ao acompanhar origin/$branch em $path" }
    }
    & git -C $path fetch --no-tags origin $branch
    if ($LASTEXITCODE -ne 0) { throw "Falha ao buscar origin/$branch em $path" }
    & git -C $path show-ref --verify --quiet "refs/remotes/origin/$branch"
    if ($LASTEXITCODE -ne 0) { throw "Referencia origin/$branch ausente em $path" }
  }
}

$registered = @{}
foreach ($repo in (Invoke-Orca repo list).repos) {
  $registered[[IO.Path]::GetFullPath($repo.path)] = $repo
}

foreach ($project in @('IRIS', 'SISPAC') + @($bases.Keys)) {
  $path = Join-Path $Projetos $project
  $kind = if ($bases.Contains($project)) { 'git' } else { 'folder' }
  $repo = $registered[$path]
  if (-not $repo) { $repo = (Invoke-Orca repo add --path $path --kind $kind).repo }
  if ($repo.kind -ne $kind) { throw "Tipo inesperado no Orca para $path ($($repo.kind))." }
  if ($kind -eq 'git') {
    $ref = "origin/$($bases[$project])"
    if ($repo.worktreeBaseRef -ne $ref) {
      $null = Invoke-Orca repo set-base-ref --repo "id:$($repo.id)" --ref $ref
    }
    Write-Host "$project -> $ref"
  }
}

Write-Host 'Confira os membros de IRIS e SISPAC no Orca. Veja ade/README.md.'
