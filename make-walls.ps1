Add-Type -AssemblyName System.Drawing

function Draw-Star($g, $cx, $cy, $ro, $ri, $color) {
  $pts = New-Object System.Collections.Generic.List[System.Drawing.PointF]
  for ($i = 0; $i -lt 10; $i++) {
    $r = if ($i % 2 -eq 0) { $ro } else { $ri }
    $a = (-90 + $i * 36) * [math]::PI / 180
    $x = [single]($cx + $r * [math]::Cos($a))
    $y = [single]($cy + $r * [math]::Sin($a))
    $pts.Add((New-Object System.Drawing.PointF($x, $y)))
  }
  $b = New-Object System.Drawing.SolidBrush($color)
  $g.FillPolygon($b, $pts.ToArray())
  $b.Dispose()
}

function New-Wall($path, $bg, $ring, $txt, $acc) {
  $bmp = New-Object System.Drawing.Bitmap(1920, 1080)
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.SmoothingMode = 'AntiAlias'
  $g.TextRenderingHint = 'AntiAliasGridFit'
  $cBg = [System.Drawing.ColorTranslator]::FromHtml($bg)
  $cRing = [System.Drawing.ColorTranslator]::FromHtml($ring)
  $cTxt = [System.Drawing.ColorTranslator]::FromHtml($txt)
  $cAcc = [System.Drawing.ColorTranslator]::FromHtml($acc)
  $g.Clear($cBg)
  $cx = 960.0
  $cy = 500.0
  $pen = New-Object System.Drawing.Pen($cRing, 24)
  $g.DrawEllipse($pen, ($cx - 280), ($cy - 280), 560, 560)
  $pen.Dispose()
  $bR = New-Object System.Drawing.SolidBrush($cAcc)
  $g.FillEllipse($bR, ($cx - 150), ($cy - 215), 110, 110)
  $bBg = New-Object System.Drawing.SolidBrush($cBg)
  $g.FillEllipse($bBg, ($cx - 118), ($cy - 232), 100, 100)
  Draw-Star $g ($cx + 30) ($cy - 165) 42 17 $cAcc
  $bR.Dispose()
  $bBg.Dispose()
  $font = New-Object System.Drawing.Font('Segoe UI', 150, [System.Drawing.FontStyle]::Bold, [System.Drawing.GraphicsUnit]::Pixel)
  $brush = New-Object System.Drawing.SolidBrush($cTxt)
  $fmt = New-Object System.Drawing.StringFormat
  $fmt.Alignment = 'Center'
  $fmt.LineAlignment = 'Center'
  $rect = New-Object System.Drawing.RectangleF(($cx - 350), ($cy - 80), 700, 320)
  $g.DrawString('0xOS', $font, $brush, $rect, $fmt)
  $pen2 = New-Object System.Drawing.Pen($cRing, 6)
  $g.DrawLine($pen2, ($cx - 160), ($cy + 215), ($cx + 160), ($cy + 215))
  $pen2.Dispose()
  $font.Dispose()
  $brush.Dispose()
  $fmt.Dispose()
  $font2 = New-Object System.Drawing.Font('Segoe UI', 28, [System.Drawing.FontStyle]::Regular, [System.Drawing.GraphicsUnit]::Pixel)
  $brush2 = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(180, 200, 200, 205))
  $fmt2 = New-Object System.Drawing.StringFormat
  $fmt2.Alignment = 'Center'
  $g.DrawString('Fatih Board Edition', $font2, $brush2, (New-Object System.Drawing.RectangleF(($cx - 300), ($cy + 230), 600, 60)), $fmt2)
  $font2.Dispose()
  $brush2.Dispose()
  $fmt2.Dispose()
  $g.Dispose()
  $bmp.Save($path, [System.Drawing.Imaging.ImageFormat]::Png)
  $bmp.Dispose()
}

$a = "C:\Users\drc_3\Desktop\0xos-build\0xOS\assets"
New-Wall "$a\wall-dark.png" "#0a0a0c" "#e30613" "#f2f2f4" "#e30613"
New-Wall "$a\wall-blue.png" "#0d3b8c" "#e30613" "#ffffff" "#e30613"
New-Wall "$a\wall-black.png" "#000000" "#e30613" "#ffffff" "#e30613"
Get-ChildItem "$a\wall-*.png" | Select-Object Name, Length
