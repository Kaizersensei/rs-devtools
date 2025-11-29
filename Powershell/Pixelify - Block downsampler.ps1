Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

$form                = New-Object Windows.Forms.Form
$form.Text           = "Pixelify"
$form.Width          = 1000
$form.Height         = 600
$form.StartPosition  = "CenterScreen"

$picOriginal         = New-Object Windows.Forms.PictureBox
$picOriginal.Left    = 10
$picOriginal.Top     = 10
$picOriginal.Width   = 460
$picOriginal.Height  = 460
$picOriginal.BorderStyle = 'FixedSingle'
$picOriginal.SizeMode = 'Zoom'
$form.Controls.Add($picOriginal)

$picPixel            = New-Object Windows.Forms.PictureBox
$picPixel.Left       = 500
$picPixel.Top        = 10
$picPixel.Width      = 460
$picPixel.Height     = 460
$picPixel.BorderStyle = 'FixedSingle'
$picPixel.SizeMode   = 'Zoom'
$form.Controls.Add($picPixel)

$btnLoad             = New-Object Windows.Forms.Button
$btnLoad.Text        = "Choose File"
$btnLoad.Left        = 10
$btnLoad.Top         = 490
$form.Controls.Add($btnLoad)

$lblBlock            = New-Object Windows.Forms.Label
$lblBlock.Text       = "Block Size:"
$lblBlock.Left       = 120
$lblBlock.Top        = 512
$form.Controls.Add($lblBlock)

$txtBlock            = New-Object Windows.Forms.TextBox
$txtBlock.Left       = 190
$txtBlock.Top        = 490
$txtBlock.Width      = 40
$txtBlock.Text       = "8"
$form.Controls.Add($txtBlock)

$lblW                = New-Object Windows.Forms.Label
$lblW.Text           = "W:"
$lblW.Left           = 250
$lblW.Top            = 512
$form.Controls.Add($lblW)

$txtW                = New-Object Windows.Forms.TextBox
$txtW.Left           = 270
$txtW.Top            = 490
$txtW.Width          = 50
$form.Controls.Add($txtW)

$lblH                = New-Object Windows.Forms.Label
$lblH.Text           = "H:"
$lblH.Left           = 330
$lblH.Top            = 512
$form.Controls.Add($lblH)

$txtH                = New-Object Windows.Forms.TextBox
$txtH.Left           = 350
$txtH.Top            = 490
$txtH.Width          = 50
$form.Controls.Add($txtH)

$btnSave             = New-Object Windows.Forms.Button
$btnSave.Text        = "Save"
$btnSave.Left        = 420
$btnSave.Top         = 490
$form.Controls.Add($btnSave)

# --- state ---
$global:origPath = $null
$global:origImg  = $null
$global:pixImg   = $null
$global:loading  = $false

function Make-PixelImage {
    param($bmp, [int]$block)

    if (-not $bmp -or $block -le 0) { return $null }

    $outW = [math]::Max(1, [math]::Floor($bmp.Width / $block))
    $outH = [math]::Max(1, [math]::Floor($bmp.Height / $block))
    $out  = New-Object Drawing.Bitmap($outW, $outH)

    for ($y = 0; $y -lt $outH; $y++) {
        for ($x = 0; $x -lt $outW; $x++) {
            $sumR = $sumG = $sumB = 0
            for ($dy = 0; $dy -lt $block; $dy++) {
                for ($dx = 0; $dx -lt $block; $dx++) {
                    $ix = $x * $block + $dx
                    $iy = $y * $block + $dy
                    if ($ix -ge $bmp.Width -or $iy -ge $bmp.Height) { continue }
                    $px = $bmp.GetPixel($ix, $iy)
                    $sumR += $px.R; $sumG += $px.G; $sumB += $px.B
                }
            }
            $area = [math]::Max(1, $block * $block)
            $color = [Drawing.Color]::FromArgb(
                [math]::Round($sumR / $area),
                [math]::Round($sumG / $area),
                [math]::Round($sumB / $area)
            )
            $out.SetPixel($x, $y, $color)
        }
    }
    return $out
}

function Update-Preview {
    if ($global:loading) { return }
    if (-not $global:origImg) { return }

    $block = 8
    [int]::TryParse($txtBlock.Text, [ref]$block) | Out-Null
    if ($block -le 0) { $block = 8 }

    try {
        $pix = Make-PixelImage $global:origImg $block
        if (-not $pix) { return }

        $outW = 0; $outH = 0
        [int]::TryParse($txtW.Text, [ref]$outW) | Out-Null
        [int]::TryParse($txtH.Text, [ref]$outH) | Out-Null

        if ($outW -gt 0 -and $outH -gt 0) {
            $resized = New-Object Drawing.Bitmap ($outW, $outH)
            $g = [Drawing.Graphics]::FromImage($resized)
            $g.InterpolationMode = [Drawing.Drawing2D.InterpolationMode]::NearestNeighbor
            $g.PixelOffsetMode   = [Drawing.Drawing2D.PixelOffsetMode]::HighQuality
            $g.DrawImage($pix, 0, 0, $resized.Width, $resized.Height)
            $g.Dispose()
            $pix.Dispose()
            $pix = $resized
        }

        $global:pixImg = $pix
        $picPixel.Image = $pix
    } catch {
        Write-Host "Preview error: $($_.Exception.Message)"
    }
}

$btnLoad.Add_Click({
    $ofd = New-Object Windows.Forms.OpenFileDialog
    $ofd.Filter = "Image Files|*.png;*.jpg;*.jpeg;*.bmp"
    if ($ofd.ShowDialog() -eq "OK") {
        $global:loading = $true
        $global:origPath = $ofd.FileName
        $global:origImg  = [Drawing.Bitmap]::FromFile($global:origPath)
        $picOriginal.Image = $global:origImg
        $txtW.Text = $global:origImg.Width
        $txtH.Text = $global:origImg.Height
        $global:loading = $false
        Update-Preview
    }
})

foreach ($ctrl in @($txtBlock,$txtW,$txtH)) {
    $ctrl.Add_TextChanged({ if (-not $global:loading) { Update-Preview } })
}

$btnSave.Add_Click({
    if (-not $global:pixImg -or -not $global:origPath) { return }
    $dir = [IO.Path]::GetDirectoryName($global:origPath)
    $name = [IO.Path]::GetFileNameWithoutExtension($global:origPath)
    $ext = [IO.Path]::GetExtension($global:origPath)
    $savePath = Join-Path $dir "$name`_pixel.png"
    $global:pixImg.Save($savePath, [Drawing.Imaging.ImageFormat]::Png)
    [Windows.Forms.MessageBox]::Show("Saved to $savePath")
})

$form.ShowDialog()
