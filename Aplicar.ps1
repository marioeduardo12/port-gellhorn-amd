[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Larp,
    [switch]$Reverter,
    [switch]$Conferir
)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path -LiteralPath $Larp).Path
if (!(Test-Path -LiteralPath (Join-Path $root '.larp-root'))) { throw 'Escolha a pasta larp do fonte 0.13.1.' }
$manifest = Import-Csv -LiteralPath (Join-Path $PSScriptRoot 'files.csv')
function Confirm-SourceHashes([string]$column) {
    foreach ($file in $manifest) {
        $item = Join-Path $root $file.path
        if ((Get-FileHash -Algorithm SHA256 -LiteralPath $item).Hash -ne $file.$column) {
            throw "Conteúdo inesperado em $($file.path). Confira a versão, as quebras de linha e alterações locais."
        }
    }
}
$before = 'base'
$after = 'modified'
$options = @('--whitespace=error')
if ($Reverter) {
    $before = 'modified'
    $after = 'base'
    $options += '--reverse'
}
$patches = foreach ($name in '01-streaming', '02-pool', '03-visual') {
    Join-Path $PSScriptRoot "patches/$name.patch"
}
Confirm-SourceHashes $before
& git -c core.autocrlf=false -C $root apply --check @options -- @patches
if ($LASTEXITCODE -ne 0) { throw 'O Git recusou os patches na verificação.' }
if ($Conferir) { Write-Output 'Base e patches conferidos. Nenhuma alteração.'; return }
& git -c core.autocrlf=false -C $root apply @options -- @patches
if ($LASTEXITCODE -ne 0) { throw 'Falha ao aplicar os patches.' }
Confirm-SourceHashes $after
Write-Output "SHA-256 dos oito arquivos conferido ($after). Nenhum executável instalado."
