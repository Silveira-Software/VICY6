#requires -Version 5.1
[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [string]$Jogo,

    [string]$Runtime = '',

    [Parameter(Mandatory)]
    [string]$Cache,

    [Parameter(Mandatory)]
    [string]$Dados,

    [string]$HomeVictory = '',
    [string]$Streamline = '',
    [string]$FidelityFx = '',

    [ValidateSet('MaxRtxRayTracing', 'MaxQualidadeFsr3', 'MaxFpsExibidoFsr3', 'MaxFpsRenderizado', 'Qualidade720p', 'BenchmarkAB')]
    [string]$Modo = 'MaxQualidadeFsr3',

    [ValidateSet('auto', 'dlaa', 'quality', 'balanced', 'performance')]
    [string]$DlssModo = 'auto',

    [ValidateSet('auto', 'default', 'e', 'f', 'j', 'k', 'l', 'm')]
    [string]$DlssPreset = 'auto',

    [ValidateRange(1, 1000)]
    [int]$LimiteFps = 1000,

    [ValidateRange(0, 64)]
    [int]$CpusLogicas = 0,

    [ValidateRange(512, 8192)]
    [int]$MemoriaRtCardMb = 2048,

    [string]$ResolucaoTelaCheia = '',

    [switch]$RayTracing,
    [switch]$JanelaComBorda,
    [switch]$DesativarLuzAgua,
    [switch]$PainelVisivel,
    [switch]$PrioridadeAlta,
    [switch]$DryRun
)

$ErrorActionPreference = 'Stop'

$cpus = if ($CpusLogicas -gt 0) { $CpusLogicas } else { [Environment]::ProcessorCount }
$ehCaminhoExe = ($Jogo -match '\.exe$' -or (Test-Path -LiteralPath $Jogo -PathType Leaf))
$pastaJogo = if ($ehCaminhoExe) { Split-Path -Parent $Jogo } else { $Jogo }
$exeJogo = if ($ehCaminhoExe) { $Jogo } else { Join-Path $pastaJogo 'game_scarlett_master.exe' }
$exeRuntime = if ($Runtime) { $Runtime } else { Join-Path $pastaJogo 'victory.exe' }
$homeDir = if ($HomeVictory) { $HomeVictory } else { Split-Path -Parent $Cache }

if (-not $DryRun) {
    if (Get-Process -Name victory, victory-zen3, game_scarlett_master -ErrorAction SilentlyContinue) {
        throw 'Feche a sessao aberta do VIctory antes de iniciar um novo perfil.'
    }
    foreach ($obrigatorio in @($exeJogo, $exeRuntime)) {
        if (-not (Test-Path -LiteralPath $obrigatorio -PathType Leaf)) {
            throw "Arquivo obrigatorio nao encontrado: $obrigatorio"
        }
    }
    New-Item -ItemType Directory -Force -Path $Cache, $Dados, $homeDir | Out-Null
}

$pastaShaders = Join-Path $Cache 'shaders'
$qtdShaders = 0
if (Test-Path -LiteralPath $pastaShaders -PathType Container) {
    $qtdShaders = @(Get-ChildItem -LiteralPath $pastaShaders -Recurse -File -ErrorAction SilentlyContinue).Count
}
if ($qtdShaders -lt 5000 -and -not $DryRun) {
    Write-Warning ("Cache de shaders com poucas entradas ({0}). Aponte -Cache para o cache aquecido (~23 mil shaders) ou execute 'victory.exe preload' antes de medir FPS." -f $qtdShaders)
}

$usarRayTracing = ($RayTracing -or $Modo -eq 'MaxRtxRayTracing')

# Heuristica experimental por geracao RTX; ganho isolado de preset nao foi medido localmente.
$nomeGpu = ''
try {
    $gpuObj = Get-CimInstance -ClassName Win32_VideoController -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -match 'NVIDIA|GeForce|RTX|GTX|Radeon' } |
        Select-Object -First 1
    if ($gpuObj) { $nomeGpu = [string]$gpuObj.Name }
} catch {}

$presetDlssEfetivo = if ($DlssPreset -ne 'auto') {
    $DlssPreset
} elseif ($nomeGpu -match 'RTX\s*(40|50)\d{2}') {
    'k'
} else {
    'default'
}

$modoDlssEfetivo = if ($DlssModo -ne 'auto') {
    $DlssModo
} elseif ($Modo -in @('MaxQualidadeFsr3', 'Qualidade720p')) {
    'quality'
} elseif ($usarRayTracing) {
    'balanced'
} else {
    'performance'
}

$resSeriesS = switch ($modoDlssEfetivo) {
    'dlaa'        { '1080' }
    'quality'     { '720' }
    'balanced'    { '626' }
    'performance' { '540' }
    default       { '720' }
}

$usarFsr3 = ($Modo -in @('MaxRtxRayTracing', 'MaxQualidadeFsr3', 'MaxFpsExibidoFsr3'))
if ($usarFsr3) {
    $dllFsr1 = if ($FidelityFx) { Join-Path $FidelityFx 'amd_fidelityfx_loader_dx12.dll' } else { '' }
    $dllFsr2 = if ($FidelityFx) { Join-Path $FidelityFx 'amd_fidelityfx_framegeneration_dx12.dll' } else { '' }
    if (-not $DryRun -and (-not $FidelityFx -or -not (Test-Path -LiteralPath $dllFsr1 -PathType Leaf) -or -not (Test-Path -LiteralPath $dllFsr2 -PathType Leaf))) {
        Write-Warning 'DLLs assinadas do AMD FSR 3 nao encontradas em -FidelityFx. Executando sem geracao de quadros. Use get-amd-fsr.ps1 do upstream para habilitar 2x.'
        $usarFsr3 = $false
    }
}

# Heuristica baseada no aviso do upstream para CPUs de seis nucleos (host/menu.rs).
# As rodadas locais alteraram varias opcoes: nao isolam THIN nem garantem imagem integra.
$usarThin = ($cpus -ge 16)
$joinParts = if ($usarThin) { '8' } else { '1' }
$pipelineWorkers = if ($usarRayTracing -or $cpus -ge 16) { '6' } else { '4' }

$textureRoom = if ($usarRayTracing -and $usarFsr3) {
    '70'
} elseif ($usarRayTracing) {
    '76'
} elseif ($usarFsr3) {
    '82'
} else {
    '90'
}

$switches = [ordered]@{
    VICTORY_THIN                 = if ($usarThin) { '1' } else { '0' }
    VICTORY_ASYNC_SUBMIT         = '1'
    VICTORY_JOIN_PARTS           = $joinParts
    VICTORY_JOIN_COPIES          = '1'
    VICTORY_RELAY                = '2'
    VICTORY_RELAY_COPY           = '1'
    VICTORY_WIDE_BACK            = '1'
    VICTORY_CARD_STEPS           = '2'
    VICTORY_CARD_REHASH_RUNS     = '1'
    VICTORY_CARD_AWAKE           = '1'
    VICTORY_CARD_BUFFERS_MIN_KB  = '64'
    VICTORY_HELPER_PRIORITY      = '1'
    VICTORY_PASSES_HOT           = '1'
    VICTORY_PIPELINE_WORKERS     = $pipelineWorkers
    VICTORY_PIPELINE_BOOK        = '1'
    VICTORY_SCREEN_WAIT_MS       = '10000'
    VICTORY_LEAVE_OUT            = '02384a60fda6f2d0,731a39171b568298'
    VICTORY_DLSS_PRESET          = $presetDlssEfetivo
    VICTORY_MENU_S_RES           = $resSeriesS
    VICTORY_AMBIENT              = '0.8'
    VICTORY_AMBIENT_AIR          = '1.5'
    VICTORY_AMBIENT_SPECULAR     = '1'
    VICTORY_ACTIVATE_RAYS        = '1'
    VICTORY_EARLY_DEPTH          = '1'
    # Opcoes experimentais de memoria e streaming; validar imagem, memoria e FPS por cena.
    VICTORY_SLOT_EVICT           = '1'
    VICTORY_ALLOCATOR_TRIM       = '1'
    VICTORY_BUDGET_PACK          = '1'
    VICTORY_SOFT_VIEWS           = 'copies'
    VICTORY_WC_NO_BACK           = '1'
    VICTORY_WC_NO_BACK_MIN_KB    = '1024'
    VICTORY_TEXTURE_POOL         = '1'
    VICTORY_RIPE_BLOCKS          = '0'
    VICTORY_TEXTURE_NO_WAIT      = '1'
    VICTORY_TEXTURE_CATCHUP      = '0'
    VICTORY_TEXTURE_STAGE_MB     = '160'
    VICTORY_TEXTURE_STAGE_MS     = '20'
    VICTORY_TEXSPK_PASS_MS       = '12'
    VICTORY_PRELUDE_UPLOADS      = '1'
    VICTORY_SHOW_AFTER           = '1'
    VICTORY_SHOW_NEW_LATER       = '1'
    VICTORY_TABLED_REREAD        = '1'
    VICTORY_QUEUE_HOST_TEXTURES  = '0'
    VICTORY_UPLOAD_AHEAD         = '1'
    VICTORY_MAP_THREADS          = '1'
    VICTORY_INDIRECT_WINDOW      = '1'
    VICTORY_INDIRECT_BATCH       = '2'
    VICTORY_HEAP_SYNC_FIRST      = '1'
    VICTORY_HEAP_SYNC_AT_SUBMIT  = '1'
    VICTORY_SYNC_IN_PLACE        = '1'
    VICTORY_SPANS_QUICK          = '1'
    VICTORY_SYNC_FINE            = '1'
    VICTORY_FPS_LINE             = '1'
    VICTORY_PANEL                = if ($PainelVisivel -or $Modo -eq 'BenchmarkAB') { '1' } else { '0' }
    VICTORY_MFG_UNLOCKER         = '0'
    VICTORY_TEXTURE_ROOM_PERCENT = $textureRoom
}

if (-not $JanelaComBorda) {
    $switches['VICTORY_FULLSCREEN'] = '1'
    if ($ResolucaoTelaCheia) {
        $switches['VICTORY_FULLSCREEN_RES'] = $ResolucaoTelaCheia
    }
}

if ($usarRayTracing) {
    $switches['VICTORY_BVH_BUILDER'] = '1'
    $switches['VICTORY_RT_RESOLVE'] = '1'
    $switches['VICTORY_MEMORY_CARD_MB'] = [string]$MemoriaRtCardMb
}

if ($DesativarLuzAgua) {
    $switches['VICTORY_WATER_LIGHT'] = '0'
}

$cliArgs = New-Object 'System.Collections.Generic.List[string]'
$cliArgs.Add('play')
$cliArgs.Add($exeJogo)
$cliArgs.Add('--series-s')
$cliArgs.Add('--dlss')
$cliArgs.Add($modoDlssEfetivo)
if ($usarFsr3) {
    $cliArgs.Add('--fg-type')
    $cliArgs.Add('fsr')
    $cliArgs.Add('--framegen')
    $cliArgs.Add('2')
} else {
    $cliArgs.Add('--no-framegen-ready')
}
$cliArgs.Add('--fps')
$cliArgs.Add([string]$LimiteFps)

foreach ($par in $switches.GetEnumerator()) {
    $cliArgs.Add('--set')
    $cliArgs.Add("$($par.Key)=$($par.Value)")
}

$rotuloPreset = if ($presetDlssEfetivo -eq 'default') { 'Ampere Default' } else { "Preset $($presetDlssEfetivo.ToUpperInvariant())" }
$descricaoRes = switch ($resSeriesS) {
    '1080' { "1920x1080 -> 1920x1080 (DLAA Nativo $rotuloPreset)" }
    '720'  { "1280x720 -> 1920x1080 (DLSS Quality $rotuloPreset)" }
    '626'  { "1113x626 -> 1920x1080 (DLSS Balanced $rotuloPreset)" }
    '540'  { "960x540 -> 1920x1080 (DLSS Performance $rotuloPreset)" }
}

$resumoPlano = [ordered]@{
    modo                   = $Modo
    gpu_detectada          = $nomeGpu
    cpus_logicas           = $cpus
    thin_lists             = $usarThin
    ray_tracing_bvh        = $usarRayTracing
    memoria_rt_card_mb     = if ($usarRayTracing) { $MemoriaRtCardMb } else { 0 }
    tela_cheia_sem_borda   = (-not [bool]$JanelaComBorda)
    shaders_em_cache       = $qtdShaders
    resolucao_interna      = $descricaoRes
    dlss_preset            = $presetDlssEfetivo
    texture_room_percent   = [int]$textureRoom
    luz_volumetrica_agua   = (-not [bool]$DesativarLuzAgua)
    geracao_de_quadros     = if ($usarFsr3) { 'AMD FSR 3 (2x)' } else { 'desativada (FPS renderizado puro)' }
    limite_fps             = $LimiteFps
    runtime                = $exeRuntime
    cache_dir              = $Cache
    dados_dir              = $Dados
    argumentos_cli         = @($cliArgs)
}

if ($DryRun) {
    $resumoPlano | ConvertTo-Json -Depth 5
    exit 0
}

$env:VICTORY_HOME = $homeDir
$env:VICTORY_GAME_DIR = $pastaJogo
$env:VICTORY_CACHE_DIR = $Cache
$env:VICTORY_DATA_DIR = $Dados
$env:VICTORY_CONFIG = ''
$env:VICTORY_LOG = 'info'
if ($Streamline) { $env:VICTORY_STREAMLINE_DIR = $Streamline }
if ($FidelityFx) { $env:VICTORY_FIDELITYFX_DIR = $FidelityFx }

Write-Host ("Iniciando VICY6 [{0}] | {1} | RT={2} | THIN={3} | Shaders: {4} | FG: {5}" -f $Modo, $descricaoRes, $(if ($usarRayTracing) { 'BVH ON' } else { 'Off' }), $(if ($usarThin) { '1' } else { '0' }), $qtdShaders, $(if ($usarFsr3) { 'FSR3 2x' } else { 'Off' }))
Write-Host 'Atalhos em jogo: F1 abre menu do VIctory | F3 exibe/oculta medidor completo.'

if ($PrioridadeAlta) {
    $null = Start-Job -ScriptBlock {
        $limite = (Get-Date).AddMinutes(3)
        while ((Get-Date) -lt $limite) {
            $proc = Get-Process -Name victory, victory-zen3 -ErrorAction SilentlyContinue
            if ($proc) {
                $proc | ForEach-Object { try { $_.PriorityClass = 'AboveNormal' } catch {} }
                break
            }
            Start-Sleep -Seconds 2
        }
    }
}

& $exeRuntime @cliArgs
exit $LASTEXITCODE
