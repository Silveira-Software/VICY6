#requires -Version 5.1
[CmdletBinding()]
param(
    [string]$CodigoFonte = '',
    [ValidateSet('znver3', 'native', 'x86-64-v3')]
    [string]$ArquiteturaCpu = 'znver3',
    [string]$CargoHome = '',
    [string]$RustupHome = '',
    [string]$TargetDir = '',
    [string]$CacheParaAquecer = '',
    [string]$DestinoBinario = '',
    [switch]$AquecerPipelines,
    [switch]$DryRun
)

$ErrorActionPreference = 'Stop'

$raizRepo = (Get-Item -LiteralPath (Split-Path $PSScriptRoot -Parent)).FullName
if (-not $CodigoFonte) {
    $CodigoFonte = Join-Path $raizRepo 'upstream\VIctory-NVIDIA'
}
if (-not (Test-Path -LiteralPath (Join-Path $CodigoFonte 'Cargo.toml') -PathType Leaf)) {
    throw "Cargo.toml nao encontrado em '$CodigoFonte'. Execute 'git submodule update --init' antes de compilar."
}

$rustFlags = "-C target-cpu=$ArquiteturaCpu"
$plano = [ordered]@{
    codigo_fonte      = (Resolve-Path -LiteralPath $CodigoFonte).Path
    arquitetura_cpu   = $ArquiteturaCpu
    rustflags         = $rustFlags
    perfil_cargo      = 'release (lto=fat, codegen-units=1)'
    invalida_shaders  = $false
    destino_binario   = $DestinoBinario
    aquecer_pipelines = [bool]$AquecerPipelines
}

if ($DryRun) {
    $plano | ConvertTo-Json -Depth 4
    exit 0
}

if (Get-Process -Name victory, victory-zen3, game_scarlett_master -ErrorAction SilentlyContinue) {
    throw 'Feche o jogo antes de compilar com LTO completo (lto=fat consome varios GiB de RAM e todos os nucleos).'
}

if ($CargoHome) {
    $env:CARGO_HOME = $CargoHome
    $cargoBin = Join-Path $CargoHome 'bin'
    if (Test-Path -LiteralPath $cargoBin -PathType Container) {
        $env:PATH = "$cargoBin;$env:PATH"
    }
}
if ($RustupHome) {
    $env:RUSTUP_HOME = $RustupHome
    $tcBin = Get-ChildItem -LiteralPath (Join-Path $RustupHome 'toolchains') -Directory -ErrorAction SilentlyContinue |
        Sort-Object Name -Descending |
        Select-Object -First 1 |
        ForEach-Object { Join-Path $_.FullName 'bin' }
    if ($tcBin -and (Test-Path -LiteralPath $tcBin -PathType Container)) {
        $env:PATH = "$tcBin;$env:PATH"
    }
}
if ($TargetDir) {
    $env:CARGO_TARGET_DIR = $TargetDir
}

$env:RUSTFLAGS = $rustFlags
$env:CARGO_PROFILE_RELEASE_LTO = 'fat'
$env:CARGO_PROFILE_RELEASE_CODEGEN_UNITS = '1'

Write-Host ("Compilando VIctory-NVIDIA com target-cpu={0} (AVX2/BMI2/FMA/LZCNT/POPCNT)..." -f $ArquiteturaCpu)
Push-Location -LiteralPath $CodigoFonte
try {
    & cargo build --release --locked -p victory
    if ($LASTEXITCODE -ne 0) {
        throw "Falha na compilacao (cargo retornou $LASTEXITCODE)."
    }
} finally {
    Pop-Location
}

$pastaTarget = if ($TargetDir) { $TargetDir } else { Join-Path $CodigoFonte 'target' }
$binarioGerado = Join-Path $pastaTarget 'release\victory.exe'
if (-not (Test-Path -LiteralPath $binarioGerado -PathType Leaf)) {
    throw "Binario esperado nao foi gerado: $binarioGerado"
}

$alvoFinal = $binarioGerado
if ($DestinoBinario) {
    $pastaDestino = Split-Path -Parent $DestinoBinario
    if ($pastaDestino) { New-Item -ItemType Directory -Force -Path $pastaDestino | Out-Null }
    Copy-Item -LiteralPath $binarioGerado -Destination $DestinoBinario -Force
    $alvoFinal = $DestinoBinario
    Write-Host "Binario copiado para: $alvoFinal"
}

if ($AquecerPipelines) {
    if (-not $CacheParaAquecer -or -not (Test-Path -LiteralPath $CacheParaAquecer -PathType Container)) {
        throw 'Informe -CacheParaAquecer apontando para uma pasta de cache existente para executar o warm de pipelines.'
    }
    $env:VICTORY_CACHE_DIR = $CacheParaAquecer
    $env:VICTORY_HOST_WAVE = '32'
    $env:VICTORY_EARLY_DEPTH = '1'
    $env:VICTORY_AMBIENT = '0.8'
    $env:VICTORY_AMBIENT_AIR = '1.5'
    $env:VICTORY_AMBIENT_SPECULAR = '1'
    $env:VICTORY_LEAVE_OUT = '02384a60fda6f2d0,731a39171b568298'
    Write-Host "Aquecendo no driver os pipelines registrados em uso para '$alvoFinal'..."
    & $alvoFinal warm --used
    if ($LASTEXITCODE -ne 0) {
        Write-Warning "O comando 'warm' terminou com codigo $LASTEXITCODE."
    }
}

Write-Output $alvoFinal
