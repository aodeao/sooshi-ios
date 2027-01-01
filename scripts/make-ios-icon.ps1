# 用网站的 logo 生成 iOS 的 AppIcon（无透明通道）。
# 做法：原图四角是透明的，iOS 图标不允许透明，系统又会自己切圆角，
# 所以按行把透明区用该行边缘颜色补齐；整行透明的行沿用最近一行，避免出现异色横带。
param(
    [string]$Source = 'C:\Users\Aoder\Documents\BHHGJBNDXKCL\app\study-desktop\build\logo-src.png',
    [string]$Target = 'C:\Users\Aoder\Documents\BHHGJBNDXKCL\app\study-ios\XuexiBijiaotong\Resources\Assets.xcassets\AppIcon.appiconset\AppIcon-1024.png'
)

Add-Type -AssemblyName System.Drawing

$src = [System.Drawing.Bitmap]::FromFile($Source)
$size = 1024
$bmp = New-Object System.Drawing.Bitmap($size, $size, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.Clear([System.Drawing.Color]::FromArgb(0, 0, 0, 0))
$g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
$g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
$g.DrawImage($src, 0, 0, $size, $size)
$g.Dispose()
$src.Dispose()

$inset = 6
$info = @{}   # y -> @{ Left; Right; L; R }

for ($y = 0; $y -lt $size; $y++) {
    $left = -1
    for ($x = 0; $x -lt $size; $x++) {
        if ($bmp.GetPixel($x, $y).A -gt 200) { $left = $x; break }
    }
    if ($left -lt 0) { continue }
    $right = -1
    for ($x = $size - 1; $x -ge 0; $x--) {
        if ($bmp.GetPixel($x, $y).A -gt 200) { $right = $x; break }
    }
    if ($right -lt 0) { continue }
    $cl = $bmp.GetPixel([Math]::Min($size - 1, $left + $inset), $y)
    $cr = $bmp.GetPixel([Math]::Max(0, $right - $inset), $y)
    $info[$y] = [pscustomobject]@{
        Left  = $left
        Right = $right
        L     = [System.Drawing.Color]::FromArgb(255, $cl.R, $cl.G, $cl.B)
        R     = [System.Drawing.Color]::FromArgb(255, $cr.R, $cr.G, $cr.B)
    }
}
"有内容的行: $($info.Count) / $size"

# 把缺的行补上：先自上而下、再自下而上，最后兜底用相邻行
$last = $null
for ($y = 0; $y -lt $size; $y++) {
    if ($info.ContainsKey($y)) { $last = $info[$y]; continue }
    if ($last) {
        $info[$y] = [pscustomobject]@{ Left = -1; Right = -1; L = $last.L; R = $last.R }
    }
}
$last = $null
for ($y = $size - 1; $y -ge 0; $y--) {
    if ($info.ContainsKey($y) -and $info[$y].Left -ge 0) { $last = $info[$y]; continue }
    if ($last) {
        $info[$y] = [pscustomobject]@{ Left = -1; Right = -1; L = $last.L; R = $last.R }
    }
}

# 行间平均，压掉跳变
for ($y = 1; $y -lt $size; $y++) {
    if (-not $info.ContainsKey($y) -or -not $info.ContainsKey($y - 1)) { continue }
    $a = $info[$y]; $b = $info[$y - 1]
    $info[$y] = [pscustomobject]@{
        Left  = $a.Left
        Right = $a.Right
        L     = [System.Drawing.Color]::FromArgb(255, [int](($a.L.R + $b.L.R) / 2), [int](($a.L.G + $b.L.G) / 2), [int](($a.L.B + $b.L.B) / 2))
        R     = [System.Drawing.Color]::FromArgb(255, [int](($a.R.R + $b.R.R) / 2), [int](($a.R.G + $b.R.G) / 2), [int](($a.R.B + $b.R.B) / 2))
    }
}

for ($y = 0; $y -lt $size; $y++) {
    if (-not $info.ContainsKey($y)) { continue }
    $row = $info[$y]
    if ($row.Left -lt 0) {
        # 整行都在圆角外，整行铺同一个色
        for ($x = 0; $x -lt $size; $x++) { $bmp.SetPixel($x, $y, $row.L) }
        continue
    }
    # 往外多盖 3px，把原图圆角的抗锯齿边缘也盖掉，不然会留一圈淡轮廓
    for ($x = 0; $x -le [Math]::Min($size - 1, $row.Left + 3); $x++) { $bmp.SetPixel($x, $y, $row.L) }
    for ($x = [Math]::Max(0, $row.Right - 3); $x -lt $size; $x++) { $bmp.SetPixel($x, $y, $row.R) }
}

$dir = Split-Path -Parent $Target
if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
$flat = New-Object System.Drawing.Bitmap($size, $size, [System.Drawing.Imaging.PixelFormat]::Format24bppRgb)
$g2 = [System.Drawing.Graphics]::FromImage($flat)
$g2.DrawImage($bmp, 0, 0, $size, $size)
$g2.Dispose()
$bmp.Dispose()
$flat.Save($Target, [System.Drawing.Imaging.ImageFormat]::Png)
$flat.Dispose()

$check = [System.Drawing.Bitmap]::FromFile($Target)
"输出: $Target"
"尺寸: $($check.Width)x$($check.Height) 像素格式: $($check.PixelFormat)"
"左上角(2,2): $($check.GetPixel(2,2))"
"顶部中间(512,0): $($check.GetPixel(512,0))"
"圆角区(60,60): $($check.GetPixel(60,60))"
"中线(512,60): $($check.GetPixel(512,60))"
$check.Dispose()
