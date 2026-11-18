$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $PSScriptRoot
$source = Join-Path (Split-Path -Parent $root) 'reactor-mk1'
$reactorDir = Join-Path $root 'graphics\entities\reactor'
$previewDir = Join-Path $root 'graphics\previews'

if (-not (Test-Path -LiteralPath $source)) { throw "Reactor graphics source not found: $source" }
New-Item -ItemType Directory -Force -Path $reactorDir, $previewDir | Out-Null

$obsoleteReactorFiles = @(
  'base-back.png', 'base-front.png', 'auxiliary-tanks.png', 'shadow.png',
  'plasma-sheet.png', 'preview.png'
)
foreach ($file in $obsoleteReactorFiles) {
  $target = Join-Path $reactorDir $file
  if (Test-Path -LiteralPath $target) { Remove-Item -LiteralPath $target -Force }
}

$copies = @{
  'coils\coils.png' = 'coils.png'
  'coils\coils-glow-sheet.png' = 'coils-glow-sheet.png'
  'plasma\plasma-empty.png' = 'plasma-empty.png'
  'plasma\plasma-idle-sheet.png' = 'plasma-idle-sheet.png'
  'plasma\plasma-generating-sheet.png' = 'plasma-generating-sheet.png'
}
foreach ($entry in $copies.GetEnumerator()) {
  $from = Join-Path $source $entry.Key
  $to = Join-Path $reactorDir $entry.Value
  if (-not (Test-Path -LiteralPath $from)) { throw "Missing source asset: $from" }
  Copy-Item -LiteralPath $from -Destination $to -Force
}

# The base platform is a user-supplied pipe-alignment test image and must not
# be overwritten by the old external reactor package.
$baseTarget = Join-Path $reactorDir 'reactor-base-no-plasma-coils.png'
if (-not (Test-Path -LiteralPath $baseTarget)) { throw "Test platform image not found: $baseTarget" }

$previewCopies = @{
  'preview\reactor-inactive.png' = 'reactor-off-preview.png'
  'preview\reactor-idle.png' = 'reactor-idle-preview.png'
  'preview\reactor-generating.png' = 'reactor-generating-preview.png'
}
foreach ($entry in $previewCopies.GetEnumerator()) {
  $from = Join-Path $source $entry.Key
  $to = Join-Path $previewDir $entry.Value
  if (-not (Test-Path -LiteralPath $from)) { throw "Missing source preview: $from" }
  Copy-Item -LiteralPath $from -Destination $to -Force
}

$obsoletePreviews = @('reactor-final-preview.png', 'reactor-geometry-preview.png')
foreach ($file in $obsoletePreviews) {
  $target = Join-Path $previewDir $file
  if (Test-Path -LiteralPath $target) { Remove-Item -LiteralPath $target -Force }
}

Write-Output "Integrated reactor graphics from $source"
