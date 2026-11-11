Add-Type -AssemblyName System.Drawing

$root = Split-Path -Parent $PSScriptRoot
$sourceDir = Join-Path $root 'Stellar_Energy_Reactor_MK1'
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

# Keep the supplied Reactor MK1 body as the back layer; the source directory is untouched.
Copy-Item -LiteralPath (Join-Path $sourceDir 'base.png') -Destination (Join-Path $reactorDir 'base-back.png') -Force
Copy-Item -LiteralPath (Join-Path $sourceDir 'shadow.png') -Destination (Join-Path $reactorDir 'shadow.png') -Force
Copy-Item -LiteralPath (Join-Path $sourceDir 'coils.png') -Destination (Join-Path $reactorDir 'coils.png') -Force
Copy-Item -LiteralPath (Join-Path $sourceDir 'coils-glow-sheet.png') -Destination (Join-Path $reactorDir 'coils-glow-sheet.png') -Force
Copy-Item -LiteralPath (Join-Path $sourceDir 'plasma-sheet.png') -Destination (Join-Path $reactorDir 'plasma-sheet.png') -Force

function New-ReactorAuxiliaryLayer {
  # Add compact industrial tanks and pipes without the four empty side frames.
  $canvas = New-Canvas 384 384
  $bitmap = $canvas.Bitmap
  $graphics = $canvas.Graphics
  $tank = New-Brush 245 38 53 63
  $tankEdge = New-Pen 255 155 175 184 3
  $tankGlow = New-Pen 180 76 205 231 3
  $pipe = New-Pen 255 109 132 145 7
  $pipeHi = New-Pen 220 92 220 242 2
  $warning = New-Brush 230 232 153 54
  $dark = New-Brush 230 21 29 36
  $bands = New-Pen 190 93 111 121 2
  foreach ($tankSpec in @(@(18, 110, 34, 58), @(332, 110, 34, 58), @(30, 274, 40, 34), @(314, 274, 40, 34))) {
    $x = $tankSpec[0]; $y = $tankSpec[1]; $w = $tankSpec[2]; $h = $tankSpec[3]
    $graphics.FillEllipse($tank, $x, $y, $w, $h)
    $graphics.DrawEllipse($tankEdge, $x, $y, $w, $h)
    $graphics.DrawLine($tankGlow, $x + ($w / 2), $y + 7, $x + ($w / 2), $y + $h - 7)
    $graphics.DrawLine($bands, $x + 5, $y + ($h / 2), $x + $w - 5, $y + ($h / 2))
  }
  foreach ($line in @(@(35, 134, 92, 151), @(349, 134, 292, 151), @(70, 291, 108, 276), @(314, 291, 276, 276))) {
    $graphics.DrawLine($pipe, $line[0], $line[1], $line[2], $line[3])
    $graphics.DrawLine($pipeHi, $line[0], $line[1], $line[2], $line[3])
  }
  foreach ($point in @(@(88, 134), @(88, 250), @(296, 134), @(296, 250))) {
    $graphics.FillEllipse($dark, $point[0] - 10, $point[1] - 10, 20, 20)
    $graphics.FillEllipse($warning, $point[0] - 5, $point[1] - 5, 10, 10)
  }
  $tank.Dispose(); $tankEdge.Dispose(); $tankGlow.Dispose(); $pipe.Dispose(); $pipeHi.Dispose(); $warning.Dispose(); $dark.Dispose(); $bands.Dispose(); $graphics.Dispose()
  return $bitmap
}

function New-ReactorFrontLayer {
  # Preserve the lower center protective guard from the in-game reference.
  $canvas = New-Canvas 384 384
  $bitmap = $canvas.Bitmap
  $graphics = $canvas.Graphics
  $metal = New-Pen 255 117 133 143 12
  $metalHi = New-Pen 255 213 224 227 4
  $dark = New-Brush 235 30 39 46
  $graphics.DrawArc($metal, 104, 128, 176, 176, 18, 144)
  $graphics.DrawArc($metalHi, 108, 132, 168, 168, 20, 138)
  $graphics.FillRectangle($dark, 138, 286, 108, 22)
  $graphics.DrawRectangle($metalHi, 138, 286, 108, 22)
  $metal.Dispose(); $metalHi.Dispose(); $dark.Dispose(); $graphics.Dispose()
  return $bitmap
}

$auxPath = Join-Path $reactorDir 'auxiliary-tanks.png'
$frontPath = Join-Path $reactorDir 'base-front.png'
Save-Bitmap (New-ReactorAuxiliaryLayer) $auxPath
Save-Bitmap (New-ReactorFrontLayer) $frontPath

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
Save-Bitmap (New-HeaterImage) $heaterPath

function New-ReactorComposite {
  $sourcePreview = [System.Drawing.Image]::FromFile((Join-Path $sourceDir 'preview-active.png'))
  $canvas = New-Object System.Drawing.Bitmap($sourcePreview.Width, $sourcePreview.Height, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
  $graphics = [System.Drawing.Graphics]::FromImage($canvas)
  $graphics.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
  $graphics.Clear([System.Drawing.Color]::Transparent)
  $graphics.DrawImage($sourcePreview, 0, 0, $sourcePreview.Width, $sourcePreview.Height)
  $aux = [System.Drawing.Image]::FromFile($auxPath)
  $front = [System.Drawing.Image]::FromFile($frontPath)
  $graphics.DrawImage($aux, 0, 0, $canvas.Width, $canvas.Height)
  $graphics.DrawImage($front, 0, 0, $canvas.Width, $canvas.Height)
  $aux.Dispose(); $front.Dispose(); $sourcePreview.Dispose(); $graphics.Dispose()
  return $canvas
}

$reactorPreviewPath = Join-Path $reactorDir 'preview.png'
$reactorFinalPreviewPath = Join-Path $previewDir 'reactor-final-preview.png'
Save-Bitmap (New-ReactorComposite) $reactorPreviewPath
Copy-Item -LiteralPath $reactorPreviewPath -Destination $reactorFinalPreviewPath -Force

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

New-GridPreview (Join-Path $previewDir 'reactor-geometry-preview.png') 'Stellar Plasma Reactor MK1' '10 x 10 tiles' $reactorFinalPreviewPath
New-GridPreview (Join-Path $previewDir 'heater-geometry-preview.png') 'Stellar Plasma Heater MK1' '8 x 8 tiles; hot/water/steam/cold ports' $heaterPath
New-GridPreview (Join-Path $previewDir 'turbine-geometry-preview.png') 'Stellar Plasma Turbine MK1' '6 x 6 tiles' $null
