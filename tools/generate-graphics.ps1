Add-Type -AssemblyName System.Drawing

# Reactor assets are copied exclusively by integrate-reactor-graphics.ps1 from
# the external reactor-mk1 package. This script only regenerates shared
# non-reactor assets and the heater/turbine QA previews.

$root = Split-Path -Parent $PSScriptRoot
$reactorDir = Join-Path $root 'graphics\entities\reactor'
$heaterDir = Join-Path $root 'graphics\entities\heater'
$fluidDir = Join-Path $root 'graphics\fluids'
$iconDir = Join-Path $root 'graphics\icons'
$previewDir = Join-Path $root 'graphics\previews'

foreach ($directory in @($reactorDir, $heaterDir, $fluidDir, $iconDir, $previewDir)) {
  New-Item -ItemType Directory -Force -Path $directory | Out-Null
}

function New-Brush([int]$a, [int]$r, [int]$g, [int]$b) {
  return New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb($a, $r, $g, $b))
}

function New-Pen([int]$a, [int]$r, [int]$g, [int]$b, [float]$width) {
  return New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb($a, $r, $g, $b), $width)
}

function Save-Bitmap($bitmap, $path) {
  $bitmap.Save($path, [System.Drawing.Imaging.ImageFormat]::Png)
  $bitmap.Dispose()
}

function New-Canvas([int]$width, [int]$height) {
  $bitmap = New-Object System.Drawing.Bitmap($width, $height, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
  $graphics = [System.Drawing.Graphics]::FromImage($bitmap)
  $graphics.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
  $graphics.Clear([System.Drawing.Color]::Transparent)
  return @{ Bitmap = $bitmap; Graphics = $graphics }
}

function Draw-Glow($graphics, [int]$x, [int]$y, [int]$size, [int]$r, [int]$g, [int]$b) {
  foreach ($step in 3..1) {
    $alpha = 18 * (4 - $step)
    $brush = New-Brush $alpha $r $g $b
    $offset = [int](($size * ($step - 1)) / 6)
    $graphics.FillEllipse($brush, $x - $offset, $y - $offset, $size + ($offset * 2), $size + ($offset * 2))
    $brush.Dispose()
  }
}

function New-DropIcon([bool]$hot) {
  $canvas = New-Canvas 128 128
  $bitmap = $canvas.Bitmap
  $graphics = $canvas.Graphics
  if ($hot) {
    Draw-Glow $graphics 64 65 66 75 230 255
    $outer = New-Brush 255 26 157 210
    $inner = New-Brush 255 132 248 255
    $core = New-Brush 235 245 255 255
    $outline = New-Pen 255 190 255 255 3
    $accent = New-Pen 220 255 255 255 2
  } else {
    Draw-Glow $graphics 64 65 60 48 96 220
    $outer = New-Brush 255 36 52 142
    $inner = New-Brush 255 83 112 220
    $core = New-Brush 190 168 210 255
    $outline = New-Pen 255 92 160 244 3
    $accent = New-Pen 180 178 216 255 2
  }
  $path = New-Object System.Drawing.Drawing2D.GraphicsPath
  $path.AddBezier(64, 8, 27, 42, 19, 61, 25, 84)
  $path.AddBezier(31, 107, 52, 119, 64, 119, 77, 119)
  $path.AddBezier(98, 116, 108, 99, 103, 77, 92, 58)
  $path.AddBezier(83, 42, 71, 20, 64, 8, 64, 8)
  $graphics.FillPath($outer, $path)
  $graphics.DrawPath($outline, $path)
  $path.Dispose()
  $graphics.FillEllipse($inner, 36, 53, 56, 48)
  $graphics.FillEllipse($core, 48, 60, 30, 28)
  $graphics.DrawArc($accent, 38, 45, 45, 43, 205, 105)
  $graphics.DrawArc($accent, 49, 58, 35, 30, 20, 120)
  $graphics.DrawLine($accent, 44, 91, 78, 91)
  $outer.Dispose(); $inner.Dispose(); $core.Dispose(); $outline.Dispose(); $accent.Dispose(); $graphics.Dispose()
  return $bitmap
}

function New-FuelCellIcon {
  $canvas = New-Canvas 128 128
  $bitmap = $canvas.Bitmap
  $graphics = $canvas.Graphics
  $shadow = New-Brush 90 0 0 0
  $body = New-Brush 255 38 51 61
  $bodyEdge = New-Pen 255 166 184 191 4
  $cap = New-Brush 255 87 105 114
  $capEdge = New-Pen 255 213 224 227 3
  $window = New-Brush 255 12 111 151
  $core = New-Brush 235 139 246 255
  $coreGlow = New-Pen 210 207 252 255 3
  $contact = New-Brush 255 207 126 49
  $contactEdge = New-Pen 255 251 191 93 2
  $graphics.FillEllipse($shadow, 20, 101, 88, 15)
  $graphics.FillRectangle($body, 25, 25, 78, 78)
  $graphics.FillEllipse($body, 25, 12, 78, 30)
  $graphics.FillEllipse($body, 25, 86, 78, 30)
  $graphics.DrawRectangle($bodyEdge, 25, 25, 78, 78)
  $graphics.FillEllipse($cap, 30, 14, 68, 20)
  $graphics.DrawEllipse($capEdge, 30, 14, 68, 20)
  $graphics.FillEllipse($cap, 30, 94, 68, 20)
  $graphics.DrawEllipse($capEdge, 30, 94, 68, 20)
  $graphics.FillRectangle($window, 44, 47, 40, 32)
  $graphics.FillEllipse($window, 44, 39, 40, 16)
  $graphics.FillEllipse($window, 44, 71, 40, 16)
  $graphics.FillEllipse($core, 50, 47, 28, 32)
  $graphics.DrawEllipse($coreGlow, 49, 46, 30, 34)
  $graphics.DrawLine($coreGlow, 58, 52, 71, 71)
  $graphics.FillRectangle($contact, 18, 52, 10, 24)
  $graphics.DrawRectangle($contactEdge, 18, 52, 10, 24)
  $graphics.FillRectangle($contact, 100, 52, 10, 24)
  $graphics.DrawRectangle($contactEdge, 100, 52, 10, 24)
  $shadow.Dispose(); $body.Dispose(); $bodyEdge.Dispose(); $cap.Dispose(); $capEdge.Dispose()
  $window.Dispose(); $core.Dispose(); $coreGlow.Dispose(); $contact.Dispose(); $contactEdge.Dispose(); $graphics.Dispose()
  return $bitmap
}

Save-Bitmap (New-DropIcon $true) (Join-Path $fluidDir 'hot-plasma.png')
Save-Bitmap (New-DropIcon $false) (Join-Path $fluidDir 'cold-plasma.png')
Save-Bitmap (New-FuelCellIcon) (Join-Path $iconDir 'plasma-fuel-cell-mk1.png')

function New-HeaterImage {
  $canvas = New-Canvas 512 512
  $bitmap = $canvas.Bitmap
  $graphics = $canvas.Graphics
  $shadow = New-Brush 105 0 0 0
  $graphics.FillEllipse($shadow, 43, 420, 426, 65)
  $shadow.Dispose()
  $body = New-Brush 255 29 40 51
  $edge = New-Pen 255 142 161 172 9
  $innerEdge = New-Pen 255 72 90 103 5
  $graphics.FillRectangle($body, 54, 80, 404, 352)
  $graphics.DrawRectangle($edge, 54, 80, 404, 352)
  $graphics.DrawRectangle($innerEdge, 78, 104, 356, 304)
  $body.Dispose(); $edge.Dispose(); $innerEdge.Dispose()
  $hotGlow = New-Brush 55 255 126 44
  $graphics.FillEllipse($hotGlow, 130, 136, 252, 252)
  $hotGlow.Dispose()
  $chamber = New-Brush 255 38 57 70
  $chamberEdge = New-Pen 255 104 135 151 7
  $graphics.FillEllipse($chamber, 139, 145, 234, 234)
  $graphics.DrawEllipse($chamberEdge, 139, 145, 234, 234)
  $chamber.Dispose(); $chamberEdge.Dispose()
  $plasma = New-Brush 245 24 186 231
  $plasmaCore = New-Brush 185 207 250 255
  $graphics.FillEllipse($plasma, 164, 170, 184, 184)
  $graphics.FillEllipse($plasmaCore, 187, 193, 138, 138)
  $plasma.Dispose(); $plasmaCore.Dispose()
  $coil = New-Pen 255 207 126 49 18
  $coilHi = New-Pen 255 251 191 93 4
  foreach ($arc in @(@(103, 125, 115, 265, 110, 142), @(294, 125, 115, 265, -72, 142))) {
    $graphics.DrawArc($coil, $arc[0], $arc[1], $arc[2], $arc[3], $arc[4], $arc[5])
    $graphics.DrawArc($coilHi, $arc[0] + 2, $arc[1] + 2, $arc[2], $arc[3], $arc[4], $arc[5])
  }
  $coil.Dispose(); $coilHi.Dispose()
  $module = New-Brush 255 35 48 59
  $moduleEdge = New-Pen 255 141 159 169 4
  foreach ($rect in @(@(96, 218, 45, 78), @(371, 218, 45, 78), @(203, 117, 106, 34), @(203, 361, 106, 34))) {
    $graphics.FillRectangle($module, $rect[0], $rect[1], $rect[2], $rect[3])
    $graphics.DrawRectangle($moduleEdge, $rect[0], $rect[1], $rect[2], $rect[3])
  }
  $module.Dispose(); $moduleEdge.Dispose()
  $pipe = New-Pen 255 145 166 178 12
  $pipeHi = New-Pen 230 90 220 243 4
  $graphics.DrawLine($pipe, 28, 256, 96, 256)
  $graphics.DrawLine($pipeHi, 28, 256, 96, 256)
  $graphics.DrawLine($pipe, 416, 256, 484, 256)
  $graphics.DrawLine($pipeHi, 416, 256, 484, 256)
  $graphics.DrawLine($pipe, 256, 28, 256, 117)
  $graphics.DrawLine($pipeHi, 256, 28, 256, 117)
  $graphics.DrawLine($pipe, 256, 395, 256, 484)
  $graphics.DrawLine($pipeHi, 256, 395, 256, 484)
  $pipe.Dispose(); $pipeHi.Dispose()
  $hotPort = New-Brush 255 255 157 53
  $waterPort = New-Brush 255 42 143 235
  $steamPort = New-Brush 255 240 248 255
  $coldPort = New-Brush 255 84 104 224
  $portEdge = New-Pen 255 190 209 217 4
  foreach ($port in @(@(12, 236, 40, 40, $hotPort), @(236, 8, 40, 40, $waterPort), @(460, 236, 40, 40, $steamPort), @(236, 464, 40, 40, $coldPort))) {
    $graphics.FillEllipse($port[4], $port[0], $port[1], $port[2], $port[3])
    $graphics.DrawEllipse($portEdge, $port[0], $port[1], $port[2], $port[3])
  }
  $hotPort.Dispose(); $waterPort.Dispose(); $steamPort.Dispose(); $coldPort.Dispose(); $portEdge.Dispose()
  $panel = New-Brush 255 19 28 36
  $led = New-Brush 255 99 243 255
  $graphics.FillRectangle($panel, 190, 323, 132, 49)
  foreach ($x in @(208, 250, 292)) { $graphics.FillEllipse($led, $x, 339, 18, 18) }
  $panel.Dispose(); $led.Dispose(); $graphics.Dispose()
  return $bitmap
}

$heaterPath = Join-Path $heaterDir 'plasma-heater.png'
# The heater artwork is supplied externally at 480x320 and is intentionally
# not regenerated by this helper. Keep it available for the QA preview below.
if (-not (Test-Path -LiteralPath $heaterPath)) {
  throw "Missing supplied heater artwork: $heaterPath"
}

function New-GridPreview($path, $title, $box, $imagePath) {
  $canvas = New-Object System.Drawing.Bitmap(900, 650, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
  $draw = [System.Drawing.Graphics]::FromImage($canvas)
  $draw.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
  $draw.Clear([System.Drawing.Color]::FromArgb(20, 25, 31))
  $gridPen = New-Pen 90 105 120 132 1
  for ($x = 50; $x -lt 850; $x += 32) { $draw.DrawLine($gridPen, $x, 80, $x, 600) }
  for ($y = 80; $y -lt 610; $y += 32) { $draw.DrawLine($gridPen, 50, $y, 850, $y) }
  $gridPen.Dispose()
  $titleFont = New-Object System.Drawing.Font('Arial', 22, [System.Drawing.FontStyle]::Bold)
  $smallFont = New-Object System.Drawing.Font('Arial', 15, [System.Drawing.FontStyle]::Regular)
  $white = New-Brush 255 235 242 246
  $muted = New-Brush 255 178 192 203
  $draw.DrawString($title, $titleFont, $white, 50, 25)
  $draw.DrawString(('Collision/selection footprint: ' + $box), $smallFont, $muted, 50, 52)
  if ($imagePath -and (Test-Path $imagePath)) {
    $image = [System.Drawing.Image]::FromFile($imagePath)
    $scale = [Math]::Min(520 / $image.Width, 460 / $image.Height)
    $width = [int]($image.Width * $scale)
    $height = [int]($image.Height * $scale)
    $draw.DrawImage($image, 450 - ($width / 2), 345 - ($height / 2), $width, $height)
    $image.Dispose()
  }
  $boxPen = New-Pen 255 255 193 7 3
  $draw.DrawRectangle($boxPen, 190, 145, 520, 400)
  $boxPen.Dispose(); $white.Dispose(); $muted.Dispose(); $titleFont.Dispose(); $smallFont.Dispose()
  $canvas.Save($path, [System.Drawing.Imaging.ImageFormat]::Png)
  $draw.Dispose(); $canvas.Dispose()
}

New-GridPreview (Join-Path $previewDir 'heater-geometry-preview.png') 'Stellar Plasma Heater MK1' '8 x 8 tiles; hot/water/steam/cold ports' $heaterPath
New-GridPreview (Join-Path $previewDir 'turbine-geometry-preview.png') 'Stellar Plasma Turbine MK1' '6 x 6 tiles' $null
