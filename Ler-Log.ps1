[CmdletBinding()]
param([Parameter(Mandatory)][string]$Log)
$ErrorActionPreference = 'Stop'
$mesh = 'sem informação'
$barrier = 'nenhum erro identificado'
$pool = $null
$peak = $null
$budget = $null
$visual = 'sem registro'
$fg = 'sem registro'
$count = 0
$sum = 0.0
$min = [double]::PositiveInfinity
$max = 0.0
Get-Content -LiteralPath $Log -Encoding UTF8 | ForEach-Object {
    if ($_ -match 'host device: mesh shaders supported=true') { $mesh = 'sim' }
    if ($_ -match 'mesh shaders supported=false|host GPU has no mesh shaders') { $mesh = 'indisponível ou Shader Model abaixo de 6.6' }
    if ($_ -match 'no D3D12 enhanced barriers|no ID3D12Device10|no ID3D12GraphicsCommandList7') { $barrier = 'requisito ausente' }
    if ($_ -match '(\d+) MB in \d+ heap\(s\).*compact=true') { $pool = [int]$Matches[1] }
    if ($_ -match 'RX 7600 foliage deferred discard') { $visual = 'ativo' }
    if ($_ -match 'frame_generation=(off|on|2x|3x|4x)\b|frame generation: (on|off)\b') { $fg = $Matches[1] + $Matches[2] }
    if ($_ -match 'own in use (\d+) MB of a budget of (\d+) MB') {
        if ([int]$Matches[1] -gt $peak) { $peak = [int]$Matches[1]; $budget = [int]$Matches[2] }
    }
    if ($_ -match 'host: ([0-9]+(?:\.[0-9]+)?) fps,.*? (\d+) draws/frame' -and [int]$Matches[2] -gt 1000) {
        $fps = [double]::Parse($Matches[1], [Globalization.CultureInfo]::InvariantCulture)
        $sum += $fps
        $count++
        $min = [Math]::Min($min, $fps)
        $max = [Math]::Max($max, $fps)
    }
}
[pscustomobject]@{
    MeshShaders_SM66 = $mesh
    EnhancedBarriers = $barrier
    PoolCompactoMB = $pool
    VisualRX7600 = $visual
    UltimoFrameGen = $fg
    PicoVRAM_MB = $peak
    OrcamentoNoPico_MB = $budget
    AmostrasAcimaDe1000Draws = $count
    FPSmedio = $(if ($count) { [Math]::Round($sum / $count, 2) })
    FPSmin = $(if ($count) { $min })
    FPSmax = $(if ($count) { $max })
}
