$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$repo = Split-Path -Parent $PSScriptRoot
$icons = New-Item -ItemType Directory -Path (Join-Path $PSScriptRoot 'icons') -Force

function New-LauncherIcon([string]$Kind, [string]$Color, [string]$File) {
    # ICO directory followed by lossless PNG frames. Draw at each Windows display size.
    $sizes = 16,24,32,48,64,128,256
    $stream = [IO.MemoryStream]::new()
    $writer = [IO.BinaryWriter]::new($stream)
    $writer.Write([uint16]0)
    $writer.Write([uint16]1)
    $writer.Write([uint16]$sizes.Count)
    $data = [IO.MemoryStream]::new()
    $bg = [Drawing.SolidBrush]::new([Drawing.ColorTranslator]::FromHtml($Color))
    $pen = [Drawing.Pen]::new([Drawing.Color]::White, 3.4)
    $pen.StartCap = $pen.EndCap = [Drawing.Drawing2D.LineCap]::Round
    $pen.LineJoin = [Drawing.Drawing2D.LineJoin]::Round
    $shape = [Drawing.Drawing2D.GraphicsPath]::new()
    $shape.AddArc(1,1,22,22,180,90)
    $shape.AddArc(41,1,22,22,270,90)
    $shape.AddArc(41,41,22,22,0,90)
    $shape.AddArc(1,41,22,22,90,90)
    $shape.CloseFigure()
    foreach ($n in $sizes) {
        $image = [Drawing.Bitmap]::new($n,$n)
        $g = [Drawing.Graphics]::FromImage($image)
        $g.SmoothingMode = 'AntiAlias'
        $g.ScaleTransform($n/64.0,$n/64.0)
        $g.FillPath($bg,$shape)
        switch ($Kind) {
            'library' {
                $g.FillPolygon([Drawing.Brushes]::White,[Drawing.Point[]]@(
                    [Drawing.Point]::new(10,23),[Drawing.Point]::new(32,12),
                    [Drawing.Point]::new(54,23),[Drawing.Point]::new(32,34)))
                foreach ($y in 32,41) {
                    $g.DrawLine($pen,13,$y,32,($y+10))
                    $g.DrawLine($pen,32,($y+10),51,$y)
                }
            }
            'new' {
                $g.DrawLines($pen,[Drawing.Point[]]@(
                    [Drawing.Point]::new(12,46),[Drawing.Point]::new(12,17),
                    [Drawing.Point]::new(26,17),[Drawing.Point]::new(31,22),
                    [Drawing.Point]::new(52,22),[Drawing.Point]::new(52,47),
                    [Drawing.Point]::new(12,47)))
                $g.DrawLine($pen,26,34,38,34)
                $g.DrawLine($pen,32,28,32,40)
            }
            'sync' {
                foreach ($turn in 1,2) {
                    $g.DrawArc($pen,14,14,36,36,193,143)
                    $g.DrawLine($pen,49,25,49,14)
                    $g.DrawLine($pen,49,25,38,25)
                    $g.TranslateTransform(64,64)
                    $g.RotateTransform(180)
                }
            }
        }
        $g.Dispose()
        $offset = $data.Position
        $image.Save($data,[Drawing.Imaging.ImageFormat]::Png)
        $image.Dispose()
        $writer.Write([byte]($n % 256))
        $writer.Write([byte]($n % 256))
        $writer.Write([uint16]0)
        $writer.Write([uint16]1)
        $writer.Write([uint16]32)
        $writer.Write([uint32]($data.Position-$offset))
        $writer.Write([uint32](6+16*$sizes.Count+$offset))
    }
    $writer.Write($data.ToArray())
    [IO.File]::WriteAllBytes($File,$stream.ToArray())
    foreach ($resource in $bg,$pen,$shape,$writer,$data,$stream) { $resource.Dispose() }
}

$shell = New-Object -ComObject WScript.Shell
$launchers = @(
    @('打开素材库','library.cmd','library','#6247DC'),
    @('新建项目','create_project.cmd','new','#098269'),
    @('同步仓库','sync.cmd','sync','#2661C4')
)
foreach ($item in $launchers) {
    $name,$target,$kind,$color = $item
    $ico = Join-Path $icons.FullName "$kind.ico"
    New-LauncherIcon $kind $color $ico
    $link = $shell.CreateShortcut((Join-Path $repo "$name.lnk"))
    $link.TargetPath = Join-Path $repo $target
    $link.WorkingDirectory = $repo
    $link.IconLocation = "$ico,0"
    $link.Description = "Bili Toys · $name"
    $link.Save()
    Write-Host "[完成] $name"
}
