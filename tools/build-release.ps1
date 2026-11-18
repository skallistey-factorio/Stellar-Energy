$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$version = '0.0.4'
$modFolder = "stellar-energy_$version"
$stagingRoot = Join-Path $root '.release-staging'
$stagingMod = Join-Path $stagingRoot $modFolder
$dist = Join-Path $root 'dist'
$archive = Join-Path $dist "$modFolder.zip"

if (Test-Path $stagingRoot) { Remove-Item -LiteralPath $stagingRoot -Recurse -Force }
New-Item -ItemType Directory -Force -Path $stagingMod, $dist | Out-Null

$files = @(
  'info.json', 'settings.lua', 'data.lua', 'data-updates.lua', 'data-final-fixes.lua', 'control.lua',
  'README.md', 'CHANGELOG.md', 'changelog.txt'
)
$directories = @('prototypes', 'scripts', 'locale', 'graphics\entities', 'graphics\icons', 'graphics\fluids', 'docs')

foreach ($file in $files) {
  Copy-Item -LiteralPath (Join-Path $root $file) -Destination (Join-Path $stagingMod $file) -Force
}
foreach ($directory in $directories) {
  $parent = Split-Path $directory -Parent
  if ($parent) { New-Item -ItemType Directory -Force -Path (Join-Path $stagingMod $parent) | Out-Null }
  Copy-Item -LiteralPath (Join-Path $root $directory) -Destination (Join-Path $stagingMod $directory) -Recurse -Force
}

# This build keeps only the supplied platform and the centered plasma-core
# sheet; the previous coil/plasma overlay assets are omitted.
$stagedReactorDir = Join-Path $stagingMod 'graphics\entities\reactor'
if (Test-Path -LiteralPath $stagedReactorDir) {
  Get-ChildItem -LiteralPath $stagedReactorDir -File |
    Where-Object { $_.Name -notin @('reactor-base-no-plasma-coils.png', 'plasma-core-sheet.png') } |
    Remove-Item -Force
}
if (Test-Path $archive) { Remove-Item -LiteralPath $archive -Force }
Compress-Archive -Path $stagingMod -DestinationPath $archive -CompressionLevel Optimal

$zip = [System.IO.Compression.ZipFile]::OpenRead($archive)
try {
  $names = @($zip.Entries | ForEach-Object { $_.FullName.Replace('\', '/') })
  if ('stellar-energy_0.0.4/info.json' -notin $names) { throw 'info.json is missing from the archive root' }
  if ('stellar-energy_0.0.4/graphics/fluids/hot-plasma.png' -notin $names) { throw 'hot-plasma.png is missing from the archive' }
  if ('stellar-energy_0.0.4/graphics/fluids/cold-plasma.png' -notin $names) { throw 'cold-plasma.png is missing from the archive' }
  if ('stellar-energy_0.0.4/graphics/icons/plasma-fuel-cell-mk1.png' -notin $names) { throw 'plasma-fuel-cell-mk1.png is missing from the archive' }
  if ('stellar-energy_0.0.4/graphics/entities/heater/plasma-heater.png' -notin $names) { throw 'plasma-heater.png is missing from the archive' }
  if ('stellar-energy_0.0.4/graphics/icons/plasma-fuel.png' -in $names) { throw 'obsolete plasma-fuel.png leaked into the archive' }
  foreach ($required in @(
    'stellar-energy_0.0.4/graphics/entities/reactor/reactor-base-no-plasma-coils.png',
    'stellar-energy_0.0.4/graphics/entities/reactor/plasma-core-sheet.png',
    'stellar-energy_0.0.4/scripts/reactor/visuals.lua',
    'stellar-energy_0.0.4/prototypes/reactors/plasma-reactor-animations.lua'
  )) {
    if ($required -notin $names) { throw "Required reactor integration file is missing: $required" }
  }
  if (($names | Where-Object { $_ -like 'stellar-energy_0.0.4/graphics/entities/reactor/*' }).Count -ne 2) {
    throw 'The test archive must contain only the platform and plasma-core artwork'
  }
  foreach ($obsolete in @('base-back.png', 'base-front.png', 'auxiliary-tanks.png', 'plasma-sheet.png', 'shadow.png')) {
    if ($names -contains "stellar-energy_0.0.4/graphics/entities/reactor/$obsolete") { throw "Obsolete reactor asset leaked into the archive: $obsolete" }
  }
  if ($names -match 'development/future-stellar-power') { throw 'Future Stellar Power leaked into the release archive' }
  if ($names -match 'graphics/previews') { throw 'Preview-only graphics leaked into the release archive' }
} finally {
  $zip.Dispose()
}

Remove-Item -LiteralPath $stagingRoot -Recurse -Force
Write-Output $archive
