$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

$vault = Split-Path $PSScriptRoot
$originals = Join-Path $vault 'References/Images/Thumbnails'
$exports = Join-Path $vault 'References/Images/Launch a Seed - Lettered'
$fonts = [Drawing.Text.PrivateFontCollection]::new()
$fonts.AddFontFile((Join-Path $vault 'References/Skills/roblox-ai-skills/skills/roblox-ui/references/fonts/FredokaOne-Regular.ttf'))
$font = $fonts.Families[0]
$white = @('#FFFFFF', '#E6F0FF')
$gold = @('#FFF7A2', '#FFC13A')
$green = @('#D8FF78', '#75DA34')
$ice = @('#EEFFFF', '#64E4FF')
$pink = @('#FFF0FC', '#FF7ED6')
$violet = @('#F4EBFF', '#AB9DFF')
$rainbow = @('#FFC166', '#FFF580', '#A4F37C', '#66DCFF', '#EAA4FF')
$navy = [Drawing.ColorTranslator]::FromHtml('#111C40')
$depth = [Drawing.ColorTranslator]::FromHtml('#080F2B')

function Add-Lettering {
    param($Canvas, [string]$Line, [int]$X, [int]$Y, [int]$Width, [int]$Height,
        [string[]]$Colors, [float]$Tilt = -4, [switch]$Center)

    $path = [Drawing.Drawing2D.GraphicsPath]::new()
    $path.AddString($Line, $font, 0, 150, [Drawing.Point]::Empty, [Drawing.StringFormat]::GenericTypographic)
    $box = $path.GetBounds()
    $factor = [Math]::Min(($Width / $box.Width), ($Height / $box.Height))
    $actualWidth = $box.Width * $factor
    if ($Center) { $X += ($Width - $actualWidth) / 2 }

    $place = [Drawing.Drawing2D.Matrix]::new()
    $place.Translate($X, $Y)
    $place.Scale($factor, $factor)
    $place.Translate(-$box.X, -$box.Y)
    $path.Transform($place)
    $place.Dispose()
    $box = $path.GetBounds()

    $stroke = [float]([Math]::Max(10, $box.Height * 0.18))
    $outline = [Drawing.Pen]::new($navy, $stroke)
    $outline.LineJoin = [Drawing.Drawing2D.LineJoin]::Round
    $under = [Drawing.Pen]::new($depth, $stroke + 4)
    $under.LineJoin = [Drawing.Drawing2D.LineJoin]::Round
    $underFill = [Drawing.SolidBrush]::new($depth)
    $fill = [Drawing.Drawing2D.LinearGradientBrush]::new(
        $box, [Drawing.ColorTranslator]::FromHtml($Colors[0]),
        [Drawing.ColorTranslator]::FromHtml($Colors[-1]), 90.0)
    if ($Colors.Length -gt 2) {
        $blend = [Drawing.Drawing2D.ColorBlend]::new($Colors.Length)
        $blend.Colors = [Drawing.Color[]]@($Colors | ForEach-Object { [Drawing.ColorTranslator]::FromHtml($_) })
        $blend.Positions = [single[]]@(0..($Colors.Length - 1) | ForEach-Object { $_ / ($Colors.Length - 1) })
        $fill.InterpolationColors = $blend
    }

    $saved = $Canvas.Save()
    $rotate = [Drawing.Drawing2D.Matrix]::new()
    $rotate.RotateAt($Tilt, [Drawing.PointF]::new(($box.Left + $box.Width / 2), ($box.Top + $box.Height / 2)))
    $Canvas.Transform = $rotate
    $shadow = $path.Clone()
    $shift = [Drawing.Drawing2D.Matrix]::new()
    $shift.Translate($stroke * 0.19, $stroke * 0.55)
    $shadow.Transform($shift)
    $Canvas.DrawPath($under, $shadow)
    $Canvas.FillPath($underFill, $shadow)
    $Canvas.DrawPath($outline, $path)
    $Canvas.FillPath($fill, $path)

    $Canvas.Restore($saved)
    foreach ($resource in @($rotate, $shift, $shadow, $path, $outline, $under, $underFill, $fill)) {
        $resource.Dispose()
    }
}

New-Item -ItemType Directory -Force -Path $exports | Out-Null
$wordmark = [Drawing.Image]::FromFile((Join-Path $vault 'References/Images/Launch a Seed wordmark.png'))
foreach ($file in Get-ChildItem -LiteralPath $originals -Filter '*.png' | Sort-Object Name) {
    $source = [Drawing.Image]::FromFile($file.FullName)
    $output = [Drawing.Bitmap]::new($source.Width, $source.Height, [Drawing.Imaging.PixelFormat]::Format24bppRgb)
    $canvas = [Drawing.Graphics]::FromImage($output)
    $canvas.SmoothingMode = 'AntiAlias'
    $canvas.InterpolationMode = 'HighQualityBicubic'
    $frame = [Drawing.Rectangle]::new(0, 0, $source.Width, $source.Height)
    $canvas.DrawImage($source, $frame, $frame, [Drawing.GraphicsUnit]::Pixel)

    switch -Regex ($file.BaseName) {
        '^thumb_1_' {
            Add-Lettering $canvas '1 IN' 109 86 275 91 $white
            Add-Lettering $canvas '1 MILLION' 100 188 813 145 $gold
        }
        '^thumb_2_' {
            Add-Lettering $canvas 'WHAT DID' 98 105 701 109 $white
            Add-Lettering $canvas 'I GROW?' 96 235 630 112 $ice
            Add-Lettering $canvas '?' 1200 405 226 255 $gold -12 -Center
        }
        '^thumb_3_' {
            Add-Lettering $canvas '20' 1240 70 610 111 $gold -4 -Center
            Add-Lettering $canvas 'ZONES!' 1240 205 610 112 $green -4 -Center
        }
        '^thumb_4_' {
            Add-Lettering $canvas 'HUGE' 106 103 544 121 $white
            Add-Lettering $canvas 'GOLD!' 100 247 608 145 $gold
        }
        '^thumb_5_' {
            Add-Lettering $canvas '50' 102 89 240 140 $white
            Add-Lettering $canvas ([string][char]0x00D7) 366 111 115 108 $ice
            Add-Lettering $canvas 'DIAMOND!' 95 251 740 111 $ice
        }
        '^thumb_6_' {
            Add-Lettering $canvas ('25' + [char]0x00D7) 95 77 394 126 $white
            Add-Lettering $canvas 'RAINBOW!' 83 234 524 111 $rainbow -5
        }
        '^thumb_7_' {
            Add-Lettering $canvas ('100' + [char]0x00D7) 102 83 552 147 $white
            Add-Lettering $canvas 'GALAXY!' 95 248 745 116 $violet
        }
        '^thumb_8_' {
            $w = 640
            $canvas.DrawImage($wordmark, 66, 44, $w, [int]($w * $wordmark.Height / $wordmark.Width))
        }
        '^thumb_9_' {
            Add-Lettering $canvas '$84Qid/s' 475 66 974 147 $green -3 -Center
        }
        '^thumb_10_' {
            Add-Lettering $canvas 'JACKPOT!' 92 154 826 157 $gold -6
        }
        '^thumb_11_' {
            Add-Lettering $canvas 'WHICH' 92 102 615 114 $white
            Add-Lettering $canvas 'ONE?!' 90 239 594 138 $gold
        }
        '^thumb_12_' {
            Add-Lettering $canvas 'SKY' 60 193 462 122 $white -4 -Center
            Add-Lettering $canvas 'GARDEN!' 60 341 462 105 $ice -4 -Center
        }
        '^thumb_13_' {
            Add-Lettering $canvas 'CANDY' 341 194 543 120 $white -4 -Center
            Add-Lettering $canvas 'RAIN!' 341 326 499 116 $pink -4 -Center
        }
        '^icon_' {
            $w = 567
            $canvas.DrawImage($wordmark, 416, 49, $w, [int]($w * $wordmark.Height / $wordmark.Width))
        }
        default { throw "Missing lettering for $($file.Name)" }
    }

    $output.Save((Join-Path $exports $file.Name), [Drawing.Imaging.ImageFormat]::Png)
    foreach ($resource in @($canvas, $output, $source)) { $resource.Dispose() }
}
$wordmark.Dispose()
$fonts.Dispose()

