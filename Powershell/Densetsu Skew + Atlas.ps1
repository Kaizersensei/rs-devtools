Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

function Show-SkewUI {
    # Create Form
    $form = New-Object System.Windows.Forms.Form
    $form.Text = "Cube Atlas Image Skewer"
    $form.Size = New-Object System.Drawing.Size(500, 350)
    $form.StartPosition = "CenterScreen"

    # Source Folder Button and Label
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

    # Destination Folder Button and Label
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

    # Angle Input Fields
    $lblAngleX = New-Object System.Windows.Forms.Label
    $lblAngleX.Text = "Skew Angle X (degrees):"
    $lblAngleX.Location = '10,100'
    $lblAngleX.AutoSize = $true

    $txtAngleX = New-Object System.Windows.Forms.TextBox
    $txtAngleX.Location = '180,100'
    $txtAngleX.Width = 50

    $lblAngleY = New-Object System.Windows.Forms.Label
    $lblAngleY.Text = "Skew Angle Y (degrees):"
    $lblAngleY.Location = '10,140'
    $lblAngleY.AutoSize = $true

    $txtAngleY = New-Object System.Windows.Forms.TextBox
    $txtAngleY.Location = '180,140'
    $txtAngleY.Width = 50

    # Canvas Padding Input
    $lblPadding = New-Object System.Windows.Forms.Label
    $lblPadding.Text = "Canvas Padding (pixels):"
    $lblPadding.Location = '250,100'
    $lblPadding.AutoSize = $true

    $txtPadding = New-Object System.Windows.Forms.TextBox
    $txtPadding.Location = '250,120'
    $txtPadding.Width = 50
    $txtPadding.Text = "10"  # Default padding

    # Feedback TextBox
    $txtFeedback = New-Object System.Windows.Forms.TextBox
    $txtFeedback.Location = '10,200'
    $txtFeedback.Size = '460,60'
    $txtFeedback.Multiline = $true
    $txtFeedback.ReadOnly = $true
    $txtFeedback.ScrollBars = 'Vertical'

    # Start Button
    $btnStart = New-Object System.Windows.Forms.Button
    $btnStart.Text = "Start Processing"
    $btnStart.Location = '180,280'
    $btnStart.Add_Click({
        $src = $txtSource.Text
        $dst = $txtDest.Text
        
        try {
            $angleX = [double]::Parse($txtAngleX.Text)
            $angleY = [double]::Parse($txtAngleY.Text)
            $padding = [int]::Parse($txtPadding.Text)
        }
        catch {
            $txtFeedback.AppendText("Invalid input values. Please enter numeric values.`r`n")
            return
        }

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

                # Original image dimensions
                $w = $img.Width
                $h = $img.Height

                # Validate input angles aren't too extreme
                if ([Math]::Abs($angleX) -gt 85 -or [Math]::Abs($angleY) -gt 85) {
                    $txtFeedback.AppendText("Warning: Extreme angles (>85°) may cause issues for $($_.Name)`r`n")
                }

                # Convert angles to radians for shear values
                $shearX = [Math]::Tan(($angleX * [Math]::PI) / 180)
                $shearY = [Math]::Tan(($angleY * [Math]::PI) / 180)

                # Validate shear values aren't infinite or too large
                if ([Math]::Abs($shearX) -gt 100 -or [Math]::Abs($shearY) -gt 100 -or [Double]::IsInfinity($shearX) -or [Double]::IsInfinity($shearY)) {
                    $txtFeedback.AppendText("Error: Skew angle too extreme for $($_.Name) - skipping.`r`n")
                    $img.Dispose()
                    return
                }

                # Create extended image with 1024px transparent padding to right and bottom
                $extendedImg = New-Object System.Drawing.Bitmap ($w + 1024), ($h + 1024)
                $extG = [System.Drawing.Graphics]::FromImage($extendedImg)
                $extG.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::NearestNeighbor
                $extG.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::None
                $extG.Clear([System.Drawing.Color]::Transparent)
                $extG.DrawImage($img, 0, 0)
                $extG.Dispose()

                # Function to create skewed image
                function Create-SkewedImage($sourceImg, $shearXVal, $shearYVal) {
                    $srcW = $sourceImg.Width
                    $srcH = $sourceImg.Height

                    # Calculate the four corners after skewing
                    $corners = @(
                        @{ X = 0 + $shearXVal * 0; Y = 0 + $shearYVal * 0 },           # (0,0)
                        @{ X = $srcW + $shearXVal * 0; Y = 0 + $shearYVal * $srcW },    # (w,0)
                        @{ X = 0 + $shearXVal * $srcH; Y = $srcH + $shearYVal * 0 },    # (0,h)
                        @{ X = $srcW + $shearXVal * $srcH; Y = $srcH + $shearYVal * $srcW } # (w,h)
                    )

                    # Find the bounding box
                    $minX = ($corners | ForEach-Object { $_.X } | Measure-Object -Minimum).Minimum
                    $maxX = ($corners | ForEach-Object { $_.X } | Measure-Object -Maximum).Maximum
                    $minY = ($corners | ForEach-Object { $_.Y } | Measure-Object -Minimum).Minimum
                    $maxY = ($corners | ForEach-Object { $_.Y } | Measure-Object -Maximum).Maximum

                    $skewedWidth = [Math]::Max(1, [Math]::Ceiling($maxX - $minX))
                    $skewedHeight = [Math]::Max(1, [Math]::Ceiling($maxY - $minY))
                    
                    if ($skewedWidth -gt 32000 -or $skewedHeight -gt 32000) {
                        throw "Skewed image would be too large"
                    }

                    # Create skewed bitmap
                    $skewed = New-Object System.Drawing.Bitmap $skewedWidth, $skewedHeight
                    $g = [System.Drawing.Graphics]::FromImage($skewed)
                    $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::NearestNeighbor
                    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::None
                    $g.Clear([System.Drawing.Color]::Transparent)

                    # Create transformation matrix
                    $matrix = New-Object System.Drawing.Drawing2D.Matrix
                    $matrix.Translate(-$minX, -$minY)
                    $matrix.Shear($shearXVal, $shearYVal, [System.Drawing.Drawing2D.MatrixOrder]::Append)

                    $g.Transform = $matrix
                    $g.DrawImage($sourceImg, 0, 0)
                    $g.Dispose()

                    return $skewed
                }

                # Function to crop to opaque bounds
                function Crop-ToOpaqueBounds($bitmap) {
                    $minX = $bitmap.Width
                    $maxX = -1
                    $minY = $bitmap.Height
                    $maxY = -1

                    # Find opaque bounds
                    for ($y = 0; $y -lt $bitmap.Height; $y++) {
                        for ($x = 0; $x -lt $bitmap.Width; $x++) {
                            $pixel = $bitmap.GetPixel($x, $y)
                            if ($pixel.A -gt 0) {
                                if ($x -lt $minX) { $minX = $x }
                                if ($x -gt $maxX) { $maxX = $x }
                                if ($y -lt $minY) { $minY = $y }
                                if ($y -gt $maxY) { $maxY = $y }
                            }
                        }
                    }

                    # If no opaque pixels found, return small transparent image
                    if ($maxX -eq -1) {
                        $empty = New-Object System.Drawing.Bitmap 1, 1
                        return $empty
                    }

                    $cropW = $maxX - $minX + 1
                    $cropH = $maxY - $minY + 1
                    
                    $cropped = New-Object System.Drawing.Bitmap $cropW, $cropH
                    $g = [System.Drawing.Graphics]::FromImage($cropped)
                    $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::NearestNeighbor
                    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::None
                    
                    $srcRect = New-Object System.Drawing.Rectangle $minX, $minY, $cropW, $cropH
                    $destRect = New-Object System.Drawing.Rectangle 0, 0, $cropW, $cropH
                    $g.DrawImage($bitmap, $destRect, $srcRect, [System.Drawing.GraphicsUnit]::Pixel)
                    $g.Dispose()

                    return $cropped
                }

                # Create the three cube faces
                $floorImg = Create-SkewedImage $extendedImg $shearX 0      # Horizontal skew only (floor - top right)
                $wallImg = Create-SkewedImage $extendedImg 0 $shearY       # Vertical skew only (wall - lower left)
                $frontImg = Crop-ToOpaqueBounds $img                       # Original cropped (front - lower right)

                # Crop skewed images to opaque bounds
                $floorCropped = Crop-ToOpaqueBounds $floorImg
                $wallCropped = Crop-ToOpaqueBounds $wallImg

                # Clean up intermediate images
                $floorImg.Dispose()
                $wallImg.Dispose()
                $extendedImg.Dispose()

                # Calculate atlas dimensions (power of 2, no stretching)
                # Position images with 16x16 grid snapping
                $gridSize = 16
                
                # Snap dimensions to grid
                $floorW = [Math]::Ceiling($floorCropped.Width / $gridSize) * $gridSize
                $floorH = [Math]::Ceiling($floorCropped.Height / $gridSize) * $gridSize
                $wallW = [Math]::Ceiling($wallCropped.Width / $gridSize) * $gridSize
                $wallH = [Math]::Ceiling($wallCropped.Height / $gridSize) * $gridSize
                $frontW = [Math]::Ceiling($frontImg.Width / $gridSize) * $gridSize
                $frontH = [Math]::Ceiling($frontImg.Height / $gridSize) * $gridSize

                # Calculate required atlas size
                $atlasW = [Math]::Max($wallW + $frontW, $floorW)
                $atlasH = $floorH + [Math]::Max($wallH, $frontH)
                
                # Round up to next power of 2
                function Get-NextPowerOf2($value) {
                    $power = 1
                    while ($power -lt $value) {
                        $power *= 2
                    }
                    return $power
                }
                
                $finalAtlasW = Get-NextPowerOf2 $atlasW
                $finalAtlasH = Get-NextPowerOf2 $atlasH

                # Create atlas
                $atlas = New-Object System.Drawing.Bitmap $finalAtlasW, $finalAtlasH
                $atlasG = [System.Drawing.Graphics]::FromImage($atlas)
                $atlasG.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::NearestNeighbor
                $atlasG.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::None
                $atlasG.Clear([System.Drawing.Color]::Transparent)

                # Place images in atlas
                # Floor: top right
                $floorX = $finalAtlasW - $floorCropped.Width
                $floorY = 0
                $atlasG.DrawImage($floorCropped, $floorX, $floorY)

                # Wall: lower left  
                $wallX = 0
                $wallY = $finalAtlasH - $wallCropped.Height
                $atlasG.DrawImage($wallCropped, $wallX, $wallY)

                # Front: lower right (under floor, right of wall)
                $frontX = $finalAtlasW - $frontImg.Width
                $frontY = $finalAtlasH - $frontImg.Height
                $atlasG.DrawImage($frontImg, $frontX, $frontY)

                $atlasG.Dispose()

                # Clean up face images
                $floorCropped.Dispose()
                $wallCropped.Dispose()
                $frontImg.Dispose()

                # Output with conflict resolution
                $baseName = $_.BaseName + "_cube-atlas"
                $newName = "$baseName.png"
                $outputPath = Join-Path $dst $newName
                $i = 1
                while (Test-Path $outputPath) {
                    $newName = "${baseName}_$i.png"
                    $outputPath = Join-Path $dst $newName
                    $i++
                }

                $atlas.Save($outputPath, [System.Drawing.Imaging.ImageFormat]::Png)

                # Clean up resources
                $img.Dispose()
                $atlas.Dispose()

                $txtFeedback.AppendText("Created cube atlas: $($_.Name) -> $newName (${finalAtlasW}x${finalAtlasH})`r`n")
                $txtFeedback.ScrollToCaret()
                $txtFeedback.Refresh()
            }
            catch {
                $txtFeedback.AppendText("Error processing $($_.Name): $($_.Exception.Message)`r`n")
                # Clean up any resources that might have been created
                if ($img) { $img.Dispose() }
                if ($extendedImg) { $extendedImg.Dispose() }
                if ($floorImg) { $floorImg.Dispose() }
                if ($wallImg) { $wallImg.Dispose() }
                if ($frontImg) { $frontImg.Dispose() }
                if ($floorCropped) { $floorCropped.Dispose() }
                if ($wallCropped) { $wallCropped.Dispose() }
                if ($atlas) { $atlas.Dispose() }
                if ($atlasG) { $atlasG.Dispose() }
            }
        }

        $txtFeedback.AppendText("Processing complete!`r`n")
    })

    $form.Controls.AddRange(@(
        $lblSource, $txtSource, $btnSource,
        $lblDest, $txtDest, $btnDest,
        $lblAngleX, $txtAngleX,
        $lblAngleY, $txtAngleY,
        $lblPadding, $txtPadding,
        $txtFeedback, $btnStart
    ))

    $form.Topmost = $true
    $form.Add_Shown({ $form.Activate() })
    [void]$form.ShowDialog()
}

Show-SkewUI