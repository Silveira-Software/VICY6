#requires -Version 5.1
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Jogo,
    [Parameter(Mandatory)][string]$CodigoFonte,
    [Parameter(Mandatory)][string]$Cache,
    [Parameter(Mandatory)][string]$DadosOrigem,
    [Parameter(Mandatory)][string]$RaizTestes,
    [Parameter(Mandatory)][string]$Streamline,
    [string]$FidelityFx = '',
    [ValidateSet('Padrao', 'SemThin')][string]$Perfil = 'SemThin',
    [ValidateSet(64, 128)][int]$BufferMinKb = 128,
    [switch]$GeracaoQuadros,
    [ValidateRange(15, 600)][int]$SegundosMedicao = 60,
    [switch]$DryRun
)

$ErrorActionPreference = 'Stop'
$binary = Join-Path $CodigoFonte 'target\release\victory.exe'
$launcher = Join-Path $CodigoFonte 'Play-VIctory.cmd'
foreach ($required in @($binary, $launcher, $Jogo, (Join-Path $Streamline 'sl.interposer.dll'))) {
    if (-not (Test-Path -LiteralPath $required -PathType Leaf)) { throw "Arquivo ausente: $required" }
}
foreach ($required in @($Cache, $DadosOrigem)) {
    if (-not (Test-Path -LiteralPath $required -PathType Container)) { throw "Pasta ausente: $required" }
}
if ($GeracaoQuadros -and (-not $FidelityFx -or -not (Test-Path -LiteralPath (Join-Path $FidelityFx 'amd_fidelityfx_framegeneration_dx12.dll')))) {
    throw 'Informe as DLLs locais do FidelityFX para solicitar geracao de quadros.'
}

# Padrao/SemThin diferem somente em THIN.
$settings = [ordered]@{}
foreach ($line in (Get-Content -LiteralPath $launcher)) {
    if ($line -match '^if not defined (VICTORY_[A-Z0-9_]+) set "\1=([^"]+)"$') {
        $settings[$Matches[1]] = $Matches[2]
    }
}
$settings['VICTORY_THIN'] = if ($Perfil -eq 'SemThin') { '0' } else { '1' }
$settings['VICTORY_CARD_BUFFERS_MIN_KB'] = [string]$BufferMinKb
$settings['VICTORY_OUTPUT'] = '1920x1080'
$settings['VICTORY_DLSS'] = '1'
$settings['VICTORY_DLSS_MODE'] = 'performance'
$settings['VICTORY_DLSS_PRESET'] = 'e'
$settings['VICTORY_FSR_FRAMEGEN'] = if ($GeracaoQuadros) { '1' } else { '0' }
$settings['VICTORY_FRAMEGEN_X'] = if ($GeracaoQuadros) { '2' } else { '0' }
$settings['VICTORY_BVH_BUILDER'] = '0'
$settings['VICTORY_TEXTURE_ROOM_PERCENT'] = '82'
$settings['VICTORY_PIPELINE_BOOK'] = '1'
$settings['VICTORY_AUTO_A'] = '75'
$settings['VICTORY_PANEL'] = '1'
$settings['VICTORY_LOG'] = 'info'
if ($SegundosMedicao -gt 0) {
    $settings['VICTORY_BENCH_WORLD_S'] = [string]$SegundosMedicao
    $settings['VICTORY_BENCH_WARMUP_S'] = '8'
    $settings['VICTORY_BENCH_MIN_DRAWS'] = '500'
    $settings['VICTORY_BENCH_ABORT_S'] = '240'
}
$plan = [ordered]@{perfil=$Perfil;binario=$binary;cache=$Cache;save_origem=$DadosOrigem;opcoes=$settings}
if ($DryRun) { $plan | ConvertTo-Json -Depth 5; return }
if (Get-Process -Name victory,victory-zen3,game_scarlett_master,ScarlettPort-Runtime -ErrorAction SilentlyContinue) {
    throw 'Existe uma sessao ou preparacao em andamento. Feche-a antes da comparacao.'
}

$round = Join-Path $RaizTestes (('{0}-{1}-{2}' -f (Get-Date -Format yyyyMMdd-HHmmss), $Perfil, $PID))
$data = Join-Path $round 'dados'
$null = New-Item -ItemType Directory -Path $data -Force
Get-ChildItem -LiteralPath $DadosOrigem -Force | Copy-Item -Destination $data -Recurse
foreach ($file in (Get-ChildItem -LiteralPath $DadosOrigem -Recurse -File)) {
    $copied = Join-Path $data $file.FullName.Substring($DadosOrigem.TrimEnd('\').Length + 1)
    if ((Get-FileHash -LiteralPath $file.FullName).Hash -ne (Get-FileHash -LiteralPath $copied).Hash) {
        throw 'A copia do save nao confere com a origem.'
    }
}
# Cada processo recebe ambiente limpo e menu proprio: F1 antigo nao sobrescreve o teste.
Get-ChildItem Env:VICTORY_* | ForEach-Object { Remove-Item -LiteralPath "Env:$($_.Name)" }
$settings['VICTORY_GAME_DIR'] = Split-Path -Parent $Jogo
$settings['VICTORY_CACHE_DIR'] = $Cache
$settings['VICTORY_DATA_DIR'] = $data
$settings['VICTORY_HOME'] = $round
$settings['VICTORY_MENU_FILE'] = Join-Path $round 'victory-settings.txt'
$settings['VICTORY_STREAMLINE_DIR'] = $Streamline
if ($FidelityFx) { $settings['VICTORY_FIDELITYFX_DIR'] = $FidelityFx }
foreach ($entry in $settings.GetEnumerator()) {
    [Environment]::SetEnvironmentVariable($entry.Key, [string]$entry.Value, 'Process')
}
$log = Join-Path $round 'runtime-err.txt'
$out = Join-Path $round 'runtime-out.txt'
$plan['opcoes'] = $settings
$plan['binario_sha256'] = (Get-FileHash -LiteralPath $binary).Hash
$plan | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath (Join-Path $round 'plano.local.json') -Encoding UTF8
$arguments = 'run "{0}" --console series-s --execute' -f $Jogo
$process = Start-Process -FilePath $binary -ArgumentList $arguments -WorkingDirectory (Split-Path -Parent $binary) `
    -WindowStyle Hidden -PassThru -RedirectStandardError $log -RedirectStandardOutput $out
[pscustomobject]@{Id=$process.Id;Perfil=$Perfil;Log=$log;Saida=$out;Pasta=$round} | ConvertTo-Json
