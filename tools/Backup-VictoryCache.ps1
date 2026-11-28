#requires -Version 5.1
[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [string]$Cache,

    [Parameter(Mandatory)]
    [string]$Destino,

    [switch]$SomenteShaders
)

$ErrorActionPreference = 'Stop'

function Test-EmDiretorio([string]$Caminho, [string]$Diretorio) {
    $raiz = $Diretorio.TrimEnd('\') + '\'
    return $Caminho.TrimEnd('\') -ieq $Diretorio.TrimEnd('\') -or
        $Caminho.StartsWith($raiz, [StringComparison]::OrdinalIgnoreCase)
}

$raizRepo = (Get-Item -LiteralPath (Split-Path $PSScriptRoot -Parent)).FullName
$cacheDir = (Get-Item -LiteralPath $Cache).FullName
$pastaDestino = (Get-Item -LiteralPath $Destino).FullName
if (-not (Test-Path -LiteralPath $cacheDir -PathType Container) -or
    -not (Test-Path -LiteralPath $pastaDestino -PathType Container)) {
    throw 'Informe duas pastas existentes.'
}
if ((Test-EmDiretorio $cacheDir $raizRepo) -or (Test-EmDiretorio $pastaDestino $raizRepo) -or
    (Test-EmDiretorio $pastaDestino $cacheDir)) {
    throw 'O cache e o destino devem ficar fora do repositório. O destino deve ficar fora do cache ativo.'
}
if (-not $SomenteShaders -and (Get-Process -Name victory, victory_sm -ErrorAction SilentlyContinue)) {
    throw 'Feche o VIctory para copiar os pipelines ou use -SomenteShaders com o jogo aberto.'
}

$pastas = @('shaders')
if (-not $SomenteShaders) { $pastas += 'pipelines' }
foreach ($nome in $pastas) {
    if (-not (Test-Path -LiteralPath (Join-Path $cacheDir $nome) -PathType Container)) {
        throw "A pasta de cache '$nome' não foi encontrada."
    }
}

$snapshot = Join-Path $pastaDestino ('victory-' + (Get-Date -Format 'yyyyMMdd-HHmmss-fff'))
New-Item -ItemType Directory -Path $snapshot | Out-Null
$estatisticas = foreach ($nome in $pastas) {
    $origem = Join-Path $cacheDir $nome
    $copia = Join-Path $snapshot $nome
    & robocopy.exe $origem $copia /E /COPY:DAT /XJ /R:1 /W:1 /XF '.tmp-*' '*.tmp' '/NFL' '/NDL' '/NJH' '/NJS' '/NP' | Write-Verbose
    if ($LASTEXITCODE -ge 8) {
        throw "Cópia incompleta em '$snapshot'. Robocopy retornou $LASTEXITCODE."
    }
    $contagem = Get-ChildItem -LiteralPath $copia -Recurse -File | Measure-Object -Property Length -Sum
    [pscustomobject]@{ Pasta = $nome; Arquivos = $contagem.Count; Bytes = [long]$contagem.Sum }
}

$resumo = [pscustomobject]@{
    Data = (Get-Date).ToString('o')
    Modo = if ($SomenteShaders) { 'shaders' } else { 'shaders e pipelines' }
    Pastas = @($estatisticas)
}
$resumo | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath (Join-Path $snapshot 'resumo-local.json') -Encoding UTF8
Write-Output $snapshot
$estatisticas
