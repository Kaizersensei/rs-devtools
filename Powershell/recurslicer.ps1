Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

function Show-SlicerUI {
    # GUI setup
    $form = New-Object System.Windows.Forms.Form
    $form.Text = "Recursive Image Tiler"
    $form.Size = New-Object System.Drawing.Size(500, 280)
    $form.StartPosition = "CenterScreen"

    # Source folder
    $lblSource = New-Object System.Windows.Forms.Label
    $lblSource.Text = "Source Folder:"
    $lblSource.Location = '10,20'
    $lblSource.AutoSize = $true

    $txtSource = New-Object System.Windows.Forms.TextBox
    $txtSource.Location = '120,20'
    $txtSource.Width = 250

    $btnSource = New-Object System.Windows.Forms.Button
    $btnSource.Text = "Browse"
    $btnSource.Location = '380,18'
    $btnSource.Add_Click({
        $fbd = New-Object System.Windows.Forms.FolderBrowserDialog
        if ($fbd.ShowDialog() -eq "OK") {
            $txtSource.Text = $fbd.SelectedPath
        }
    })

    # Destination folder
    $lblDest = New-Object System.Windows.Forms.Label
    $lblDest.Text = "Destination Folder:"
    $lblDest.Location = '10,60'
    $lblDest.AutoSize = $true

    $txtDest = New-Object System.Windows.Forms.TextBox
    $txtDest.Location = '120,60'
    $txtDest.Width = 250

    $btnDest = New-Object System.Windows.Forms.Button
    $btnDest.Text = "Browse"
    $btnDest.Location = '380,58'
    $btnDest.Add_Click({
        $fbd = New-Object System.Windows.Forms.FolderBrowserDialog
        if ($fbd.ShowDialog() -eq "OK") {
            $txtDest.Text = $fbd.SelectedPath
        }
    })

    # Tile size input
    $lblTile = New-Object System.Windows.Forms.Label
    $lblTile.Text = "Tile Size (px):"
    $lblTile.Location = '10,100'
    $lblTile.AutoSize = $true

    $txtTile = New-Object System.Windows.Forms.TextBox
    $txtTile.Location = '120,100'
    $txtTile.Width = 100

    # Feedback box
    $txtFeedback = New-Object System.Windows.Forms.TextBox
    $txtFeedback.Location = '10,140'
    $txtFeedback.Size = '460,60'
    $txtFeedback.Multiline = $true
    $txtFeedback.ReadOnly = $true
    $txtFeedback.ScrollBars = 'Vertical'

    # Start button
    $btnStart = New-Object System.Windows.Forms.Button
    $btnStart.Text = "Start Slicing"
    $btnStart.Location = '180,210'
    $btnStart.Add_Click({
        $src = $txtSource.Text
        $dst = $txtDest.Text
        $tileSize = [int]::Parse($txtTile.Text)

        if (-not (Test-Path $src)) {
            $txtFeedback.AppendText("Source folder not found.`r`n")
            return
        }
        if (-not (Test-Path $dst)) {
            $txtFeedback.AppendText("Destination folder not found.`r`n")
            return
        }

        Add-Type -AssemblyName System.Drawing

        Get-ChildItem -Path $src -Recurse -Filter *.png | ForEach-Object {
            try {
                $img = [System.Drawing.Bitmap]::FromFile($_.FullName)
                $w = $img.Width
                $h = $img.Height

                $rows = [math]::Ceiling($h / $tileSize)
                $cols = [math]::Ceiling($w / $tileSize)

                $relative = $_.FullName.Substring($src.Length).TrimStart("\")
                $relativeFolder = Split-Path $relative
                $outputFolder = Join-Path $dst $relativeFolder
                if (-not (Test-Path $outputFolder)) {
                    New-Item -Path $outputFolder -ItemType Directory -Force | Out-Null
                }

                for ($y = 0; $y -lt $rows; $y++) {
                    for ($x = 0; $x -lt $cols; $x++) {
                        $tile = New-Object System.Drawing.Bitmap $tileSize, $tileSize
                        $g = [System.Drawing.Graphics]::FromImage($tile)
                        $g.Clear([System.Drawing.Color]::Transparent)
                        $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::NearestNeighbor
                        $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::Half

                        $srcRect = New-Object System.Drawing.Rectangle ($x * $tileSize), ($y * $tileSize), $tileSize, $tileSize
                        $dstRect = New-Object System.Drawing.Rectangle 0, 0, $tileSize, $tileSize
                        $g.DrawImage($img, $dstRect, $srcRect, [System.Drawing.GraphicsUnit]::Pixel)
                        $g.Dispose()

                        $base = $_.BaseName
                        $tileName = "${base}_${y}_${x}.png"
                        $tilePath = Join-Path $outputFolder $tileName

                        $i = 1
                        while (Test-Path $tilePath) {
                            $tileName = "${base}_${y}_${x}_$i.png"
                            $tilePath = Join-Path $outputFolder $tileName
                            $i++
                        }

                        $tile.Save($tilePath, [System.Drawing.Imaging.ImageFormat]::Png)
                        $tile.Dispose()
                    }
                }

                $img.Dispose()
                $txtFeedback.AppendText("Sliced: $($_.FullName)`r`n")
            }
            catch {
                $txtFeedback.AppendText("Error processing: $($_.FullName) - $_`r`n")
            }
        }
    })

    $form.Controls.AddRange(@(
        $lblSource, $txtSource, $btnSource,
        $lblDest, $txtDest, $btnDest,
        $lblTile, $txtTile,
        $txtFeedback, $btnStart
    ))

    $form.Topmost = $true
    $form.Add_Shown({ $form.Activate() })
    [void]$form.ShowDialog()
}

Show-SlicerUI
