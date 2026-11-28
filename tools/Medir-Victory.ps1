#requires -Version 5.1
[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [string]$Log,

    [DateTimeOffset]$Desde = [DateTimeOffset]::MinValue,
    [DateTimeOffset]$Ate = [DateTimeOffset]::MaxValue,
    [ValidateRange(0, 1000000000)]
    [int]$MinDesenhos = 500,
    [switch]$ApenasAquecido
)

$ErrorActionPreference = 'Stop'
if ($Desde -ge $Ate) { throw 'A hora inicial deve ser anterior a final.' }

function Get-Percentil([double[]]$Valores, [double]$Fracao) {
    if (-not $Valores -or $Valores.Count -eq 0) { return $null }
    $ordenados = @($Valores | Sort-Object)
    $indice = [Math]::Ceiling($Fracao * $ordenados.Count) - 1
    if ($indice -lt 0) { $indice = 0 }
    return [Math]::Round($ordenados[$indice], 1)
}

$formato = [regex]('^(?<hora>\S+)\s+INFO\s+victory_gpu::host: ' +
    '(?<fps>[0-9.]+) fps, (?<ms>[0-9.]+) ms/frame \(' +
    '(?<prep>[0-9.]+) preparing: copies (?<copia>[0-9.]+) ms [^\r\n;]*?; ' +
    '(?:(?<gpu>[0-9.]+) on the GPU; )?' +
    '(?<retorno>[0-9.]+) copying back [^\r\n]*?\), (?<desenhos>\d+) draws/frame, ' +
    'dropped (?<descartados>\d+) without a host pipeline \((?<compilando>\d+) being made\)' +
    '(?: and (?<indiretos>\d+) indirect)?')
$reAgrupadas = [regex]'(?<agrupadas>[0-9.]+) of the submissions were prepared together'
$reThinEspera = [regex]'(?<espera>[0-9.]+) ms with lists in the line that were not translated yet'
$reThinTotal = [regex]'list calls translated by threads of ours per frame \(VICTORY_THIN\): \d+ in (?<thinms>[0-9.]+) ms'
$reRefreshes = [regex]'refreshes (?<refms>[0-9.]+) in \d+ flushes'
$reCardRecusa = [regex]'(?<recusas>[0-9.]+) submissions refused and waited'

$amostras = New-Object 'System.Collections.Generic.List[object]'
$agrupadas = New-Object 'System.Collections.Generic.List[double]'
$thinEsperas = New-Object 'System.Collections.Generic.List[double]'
$thinTotais = New-Object 'System.Collections.Generic.List[double]'
$refreshes = New-Object 'System.Collections.Generic.List[double]'
$cardRecusas = New-Object 'System.Collections.Generic.List[double]'

$cultura = [Globalization.CultureInfo]::InvariantCulture
$arquivo = (Get-Item -LiteralPath $Log).FullName
$fluxo = [IO.File]::Open($arquivo, [IO.FileMode]::Open, [IO.FileAccess]::Read,
    ([IO.FileShare]::ReadWrite -bor [IO.FileShare]::Delete))
try {
    $leitor = New-Object IO.StreamReader($fluxo)
    try {
        while ($null -ne ($linha = $leitor.ReadLine())) {
            if ($linha.Contains([char]27)) { $linha = $linha -replace '\x1b\[[0-9;]*m', '' }

            $horaLinha = [DateTimeOffset]::MinValue
            $espaco = $linha.IndexOf(' ')
            if ($espaco -gt 0 -and [DateTimeOffset]::TryParse($linha.Substring(0, $espaco), $cultura,
                [Globalization.DateTimeStyles]::AssumeUniversal, [ref]$horaLinha)) {
                if ($horaLinha -lt $Desde -or $horaLinha -ge $Ate) { continue }
            }

            if ($linha.Contains('were prepared together')) {
                $ma = $reAgrupadas.Match($linha)
                if ($ma.Success) { $agrupadas.Add([double]::Parse($ma.Groups['agrupadas'].Value, $cultura)) }
                continue
            }
            if ($linha.Contains('not translated yet (VICTORY_THIN)')) {
                $me = $reThinEspera.Match($linha)
                if ($me.Success) { $thinEsperas.Add([double]::Parse($me.Groups['espera'].Value, $cultura)) }
                continue
            }
            if ($linha.Contains('list calls translated by threads of ours')) {
                $mt = $reThinTotal.Match($linha)
                if ($mt.Success) { $thinTotais.Add([double]::Parse($mt.Groups['thinms'].Value, $cultura)) }
                continue
            }
            if ($linha.Contains('in the lists'' steps (refreshes ')) {
                $mr = $reRefreshes.Match($linha)
                if ($mr.Success) { $refreshes.Add([double]::Parse($mr.Groups['refms'].Value, $cultura)) }
                continue
            }
            if ($linha.Contains('submissions refused and waited')) {
                $mc = $reCardRecusa.Match($linha)
                if ($mc.Success) { $cardRecusas.Add([double]::Parse($mc.Groups['recusas'].Value, $cultura)) }
                continue
            }

            if (-not $linha.Contains('victory_gpu::host: ') -or -not $linha.Contains(' ms/frame (')) { continue }
            $m = $formato.Match($linha)
            if (-not $m.Success -or [int]$m.Groups['desenhos'].Value -lt $MinDesenhos) { continue }
            $compilando = [int]$m.Groups['compilando'].Value
            if ($ApenasAquecido -and $compilando -gt 0) { continue }
            if ($horaLinha -eq [DateTimeOffset]::MinValue) { continue }

            $gpuMs = if ($m.Groups['gpu'].Success) { [double]::Parse($m.Groups['gpu'].Value, $cultura) } else { 0.0 }
            $indiretos = if ($m.Groups['indiretos'].Success) { [int]$m.Groups['indiretos'].Value } else { 0 }

            $amostras.Add([pscustomobject]@{
                Hora = $horaLinha
                Fps = [double]::Parse($m.Groups['fps'].Value, $cultura)
                Ms = [double]::Parse($m.Groups['ms'].Value, $cultura)
                PreparacaoMs = [double]::Parse($m.Groups['prep'].Value, $cultura)
                CopiaNaPreparacaoMs = [double]::Parse($m.Groups['copia'].Value, $cultura)
                GpuMs = $gpuMs
                CopiaDeRetornoMs = [double]::Parse($m.Groups['retorno'].Value, $cultura)
                Desenhos = [int]$m.Groups['desenhos'].Value
                DescartadosSemPipeline = [int]$m.Groups['descartados'].Value
                PipelinesEmCompilacao = $compilando
                Indiretos = $indiretos
            })
        }
    } finally { $leitor.Dispose() }
} finally { $fluxo.Dispose() }

if ($amostras.Count -eq 0) { throw 'Nenhuma amostra do VIctory no intervalo e filtro informados.' }

[ordered]@{
    esquema = 1
    janelas = $amostras.Count
    janelas_aquecidas = @($amostras | Where-Object PipelinesEmCompilacao -eq 0).Count
    minimo_desenhos_por_quadro = $MinDesenhos
    primeira_amostra_utc = ($amostras.Hora | Measure-Object -Minimum).Minimum.ToUniversalTime().ToString('o')
    ultima_amostra_utc = ($amostras.Hora | Measure-Object -Maximum).Maximum.ToUniversalTime().ToString('o')
    fps_p10_das_janelas = Get-Percentil $amostras.Fps 0.1
    fps_mediana_das_janelas = Get-Percentil $amostras.Fps 0.5
    fps_melhor_janela = ($amostras.Fps | Measure-Object -Maximum).Maximum
    ms_mediana_das_janelas = Get-Percentil $amostras.Ms 0.5
    ms_p90_das_janelas = Get-Percentil $amostras.Ms 0.9
    ms_p95_das_janelas = Get-Percentil $amostras.Ms 0.95
    ms_pior_janela = ($amostras.Ms | Measure-Object -Maximum).Maximum
    ms_preparacao_mediana_das_janelas = Get-Percentil $amostras.PreparacaoMs 0.5
    ms_copia_na_preparacao_mediana_das_janelas = Get-Percentil $amostras.CopiaNaPreparacaoMs 0.5
    ms_gpu_mediana_das_janelas = Get-Percentil $amostras.GpuMs 0.5
    ms_copia_de_retorno_mediana_das_janelas = Get-Percentil $amostras.CopiaDeRetornoMs 0.5
    desenhos_por_quadro_mediana_das_janelas = Get-Percentil $amostras.Desenhos 0.5
    indiretos_por_quadro_mediana_das_janelas = Get-Percentil $amostras.Indiretos 0.5
    descartados_sem_pipeline_mediana_das_janelas = Get-Percentil $amostras.DescartadosSemPipeline 0.5
    janelas_com_pipelines_em_compilacao = @($amostras | Where-Object PipelinesEmCompilacao -gt 0).Count
    submissoes_agrupadas_mediana = Get-Percentil $agrupadas 0.5
    ms_espera_thin_mediana = Get-Percentil $thinEsperas 0.5
    ms_thin_todas_threads_mediana = Get-Percentil $thinTotais 0.5
    ms_refreshes_submissao_mediana = Get-Percentil $refreshes 0.5
    submissoes_recusadas_card_steps_mediana = Get-Percentil $cardRecusas 0.5
} | ConvertTo-Json
