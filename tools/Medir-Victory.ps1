#requires -Version 5.1
[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [string]$Log,

    [DateTimeOffset]$Desde = [DateTimeOffset]::MinValue,
    [DateTimeOffset]$Ate = [DateTimeOffset]::MaxValue,
    [ValidateRange(0, 1000000000)]
    [int]$MinDesenhos = 500
)

$ErrorActionPreference = 'Stop'
if ($Desde -ge $Ate) { throw 'A hora inicial deve ser anterior a final.' }

function Get-Percentil([double[]]$Valores, [double]$Fracao) {
    $ordenados = @($Valores | Sort-Object)
    $indice = [Math]::Ceiling($Fracao * $ordenados.Count) - 1
    return [Math]::Round($ordenados[$indice], 1)
}

$formato = [regex]('^(?<hora>\S+)\s+INFO\s+victory_gpu::host: ' +
    '(?<fps>[0-9.]+) fps, (?<ms>[0-9.]+) ms/frame \(' +
    '(?<prep>[0-9.]+) preparing: copies (?<copia>[0-9.]+) ms [^\r\n]*?; ' +
    '(?<retorno>[0-9.]+) copying back [^\r\n]*?\), (?<desenhos>\d+) draws/frame, ' +
    'dropped (?<descartados>\d+) without a host pipeline \((?<compilando>\d+) being made\)')
$amostras = New-Object 'System.Collections.Generic.List[object]'
$cultura = [Globalization.CultureInfo]::InvariantCulture
$arquivo = (Get-Item -LiteralPath $Log).FullName
$fluxo = [IO.File]::Open($arquivo, [IO.FileMode]::Open, [IO.FileAccess]::Read,
    ([IO.FileShare]::ReadWrite -bor [IO.FileShare]::Delete))
try {
    $leitor = New-Object IO.StreamReader($fluxo)
    try {
        while ($null -ne ($linha = $leitor.ReadLine())) {
            if (-not $linha.Contains('victory_gpu::host: ') -or -not $linha.Contains(' ms/frame (')) { continue }
            if ($linha.Contains([char]27)) { $linha = $linha -replace '\x1b\[[0-9;]*m', '' }
            $m = $formato.Match($linha)
            if (-not $m.Success -or [int]$m.Groups['desenhos'].Value -lt $MinDesenhos) { continue }
            $hora = [DateTimeOffset]::MinValue
            if (-not [DateTimeOffset]::TryParse($m.Groups['hora'].Value, $cultura,
                [Globalization.DateTimeStyles]::AssumeUniversal, [ref]$hora)) { continue }
            if ($hora -lt $Desde -or $hora -ge $Ate) { continue }

            $amostras.Add([pscustomobject]@{
                Hora = $hora
                Fps = [double]::Parse($m.Groups['fps'].Value, $cultura)
                Ms = [double]::Parse($m.Groups['ms'].Value, $cultura)
                PreparacaoMs = [double]::Parse($m.Groups['prep'].Value, $cultura)
                CopiaNaPreparacaoMs = [double]::Parse($m.Groups['copia'].Value, $cultura)
                CopiaDeRetornoMs = [double]::Parse($m.Groups['retorno'].Value, $cultura)
                Desenhos = [int]$m.Groups['desenhos'].Value
                DescartadosSemPipeline = [int]$m.Groups['descartados'].Value
                PipelinesEmCompilacao = [int]$m.Groups['compilando'].Value
            })
        }
    } finally { $leitor.Dispose() }
} finally { $fluxo.Dispose() }

if ($amostras.Count -eq 0) { throw 'Nenhuma amostra do VIctory no intervalo e filtro informados.' }

[ordered]@{
    esquema = 1
    janelas = $amostras.Count
    minimo_desenhos_por_quadro = $MinDesenhos
    primeira_amostra_utc = ($amostras.Hora | Measure-Object -Minimum).Minimum.ToUniversalTime().ToString('o')
    ultima_amostra_utc = ($amostras.Hora | Measure-Object -Maximum).Maximum.ToUniversalTime().ToString('o')
    fps_mediana_das_janelas = Get-Percentil $amostras.Fps 0.5
    ms_mediana_das_janelas = Get-Percentil $amostras.Ms 0.5
    ms_p90_das_janelas = Get-Percentil $amostras.Ms 0.9
    ms_pior_janela = ($amostras.Ms | Measure-Object -Maximum).Maximum
    ms_preparacao_mediana_das_janelas = Get-Percentil $amostras.PreparacaoMs 0.5
    ms_copia_na_preparacao_mediana_das_janelas = Get-Percentil $amostras.CopiaNaPreparacaoMs 0.5
    ms_copia_de_retorno_mediana_das_janelas = Get-Percentil $amostras.CopiaDeRetornoMs 0.5
    desenhos_por_quadro_mediana_das_janelas = Get-Percentil $amostras.Desenhos 0.5
    descartados_sem_pipeline_mediana_das_janelas = Get-Percentil $amostras.DescartadosSemPipeline 0.5
    janelas_com_pipelines_em_compilacao = @($amostras | Where-Object PipelinesEmCompilacao -gt 0).Count
} | ConvertTo-Json
