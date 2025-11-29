$chkGrid.Add_CheckedChanged({
        Draw-Segments
    })

    $txtGridSize.Add_ValueChanged({
        Draw-Segments
    })

    $chkSnap.Add_CheckedChanged({
        # Visual feedback that snapping mode changed
        $statusLabel.Text = if ($chkSnap.Checked) { "Grid snapping enabled." } else { "Grid snapping disabled." }
    })
    Add-Type -AssemblyName System.Windows.Forms
    Add-Type -AssemblyName System.Drawing

function Show-ImageSlicerUI {
    # Global variables
    $script:currentImage = $null
    $script:imageScale = 1.0
    $script:segments = @()
    $script:isDrawing = $false
    $script:startPoint = $null
    $script:currentRect = $null
    $script:selectedSegment = -1
    $script:imageOffset = @{X=0; Y=0}

    # Create main form
    $form = New-Object System.Windows.Forms.Form
    $form.Text = "Interactive Image Slicer"
    $form.Size = New-Object System.Drawing.Size(1200, 800)
    $form.StartPosition = "CenterScreen"

    # Create split container
    $splitContainer = New-Object System.Windows.Forms.SplitContainer
    $splitContainer.Dock = "Fill"
    $splitContainer.SplitterDistance = 800
    $splitContainer.Orientation = "Vertical"

    # Left panel - Image display
    $imagePanel = New-Object System.Windows.Forms.Panel
    $imagePanel.Dock = "Fill"
    $imagePanel.BackColor = [System.Drawing.Color]::DarkGray
    $imagePanel.AutoScroll = $true

    $pictureBox = New-Object System.Windows.Forms.PictureBox
    $pictureBox.SizeMode = "AutoSize"
    $pictureBox.BackColor = [System.Drawing.Color]::White

    # Right panel - Controls
    $controlPanel = New-Object System.Windows.Forms.Panel
    $controlPanel.Dock = "Fill"
    $controlPanel.Padding = New-Object System.Windows.Forms.Padding(10)

    # File controls
    $lblFile = New-Object System.Windows.Forms.Label
    $lblFile.Text = "Image File:"
    $lblFile.Location = '10,10'
    $lblFile.AutoSize = $true

    $txtImagePath = New-Object System.Windows.Forms.TextBox
    $txtImagePath.Location = '10,30'
    $txtImagePath.Width = 250
    $txtImagePath.ReadOnly = $true

    $btnBrowseImage = New-Object System.Windows.Forms.Button
    $btnBrowseImage.Text = "Browse Image"
    $btnBrowseImage.Location = '270,28'
    $btnBrowseImage.Size = '100,25'

    # Zoom controls
    $lblZoom = New-Object System.Windows.Forms.Label
    $lblZoom.Text = "Zoom: 100%"
    $lblZoom.Location = '10,70'
    $lblZoom.AutoSize = $true

    $trackZoom = New-Object System.Windows.Forms.TrackBar
    $trackZoom.Location = '10,90'
    $trackZoom.Width = 200
    $trackZoom.Minimum = 10
    $trackZoom.Maximum = 400
    $trackZoom.Value = 100
    $trackZoom.TickFrequency = 50

    # Grid controls
    $chkGrid = New-Object System.Windows.Forms.CheckBox
    $chkGrid.Text = "Show Grid"
    $chkGrid.Location = '220,90'
    $chkGrid.AutoSize = $true

    $lblGridSize = New-Object System.Windows.Forms.Label
    $lblGridSize.Text = "Grid:"
    $lblGridSize.Location = '220,115'
    $lblGridSize.AutoSize = $true

    $txtGridSize = New-Object System.Windows.Forms.NumericUpDown
    $txtGridSize.Location = '255,112'
    $txtGridSize.Width = 50
    $txtGridSize.Value = 16
    $txtGridSize.Minimum = 1
    $txtGridSize.Maximum = 512

    $chkSnap = New-Object System.Windows.Forms.CheckBox
    $chkSnap.Text = "Snap to Grid"
    $chkSnap.Location = '315,90'
    $chkSnap.AutoSize = $true
    $chkSnap.Checked = $true

    # Segment list
    $lblSegments = New-Object System.Windows.Forms.Label
    $lblSegments.Text = "Segments:"
    $lblSegments.Location = '10,140'
    $lblSegments.AutoSize = $true

    $listSegments = New-Object System.Windows.Forms.ListBox
    $listSegments.Location = '10,160'
    $listSegments.Size = '360,150'

    # Segment details
    $lblSegDetails = New-Object System.Windows.Forms.Label
    $lblSegDetails.Text = "Selected Segment:"
    $lblSegDetails.Location = '10,320'
    $lblSegDetails.AutoSize = $true

    $lblName = New-Object System.Windows.Forms.Label
    $lblName.Text = "Name:"
    $lblName.Location = '10,345'
    $lblName.AutoSize = $true

    $txtSegName = New-Object System.Windows.Forms.TextBox
    $txtSegName.Location = '60,342'
    $txtSegName.Width = 150

    $lblCoords = New-Object System.Windows.Forms.Label
    $lblCoords.Text = "X:"
    $lblCoords.Location = '10,375'
    $lblCoords.AutoSize = $true

    $txtX = New-Object System.Windows.Forms.NumericUpDown
    $txtX.Location = '25,372'
    $txtX.Width = 60
    $txtX.Maximum = 99999

    $lblY = New-Object System.Windows.Forms.Label
    $lblY.Text = "Y:"
    $lblY.Location = '95,375'
    $lblY.AutoSize = $true

    $txtY = New-Object System.Windows.Forms.NumericUpDown
    $txtY.Location = '110,372'
    $txtY.Width = 60
    $txtY.Maximum = 99999

    $lblW = New-Object System.Windows.Forms.Label
    $lblW.Text = "W:"
    $lblW.Location = '180,375'
    $lblW.AutoSize = $true

    $txtW = New-Object System.Windows.Forms.NumericUpDown
    $txtW.Location = '200,372'
    $txtW.Width = 60
    $txtW.Maximum = 99999

    $lblH = New-Object System.Windows.Forms.Label
    $lblH.Text = "H:"
    $lblH.Location = '270,375'
    $lblH.AutoSize = $true

    $txtH = New-Object System.Windows.Forms.NumericUpDown
    $txtH.Location = '285,372'
    $txtH.Width = 60
    $txtH.Maximum = 99999

    # Buttons
    $btnUpdateSeg = New-Object System.Windows.Forms.Button
    $btnUpdateSeg.Text = "Update Segment"
    $btnUpdateSeg.Location = '10,405'
    $btnUpdateSeg.Size = '100,30'

    $btnDeleteSeg = New-Object System.Windows.Forms.Button
    $btnDeleteSeg.Text = "Delete Segment"
    $btnDeleteSeg.Location = '120,405'
    $btnDeleteSeg.Size = '100,30'

    $btnClearAll = New-Object System.Windows.Forms.Button
    $btnClearAll.Text = "Clear All"
    $btnClearAll.Location = '230,405'
    $btnClearAll.Size = '80,30'

    # Load/Save controls
    $btnLoadSegments = New-Object System.Windows.Forms.Button
    $btnLoadSegments.Text = "Load Segments"
    $btnLoadSegments.Location = '10,450'
    $btnLoadSegments.Size = '100,30'

    $btnSaveSegments = New-Object System.Windows.Forms.Button
    $btnSaveSegments.Text = "Save Segments"
    $btnSaveSegments.Location = '120,450'
    $btnSaveSegments.Size = '100,30'

    # Export controls
    $lblExport = New-Object System.Windows.Forms.Label
    $lblExport.Text = "Export Directory:"
    $lblExport.Location = '10,500'
    $lblExport.AutoSize = $true

    $txtExportPath = New-Object System.Windows.Forms.TextBox
    $txtExportPath.Location = '10,520'
    $txtExportPath.Width = 250

    $btnBrowseExport = New-Object System.Windows.Forms.Button
    $btnBrowseExport.Text = "Browse"
    $btnBrowseExport.Location = '270,518'
    $btnBrowseExport.Size = '80,25'

    $btnExport = New-Object System.Windows.Forms.Button
    $btnExport.Text = "Export Segments"
    $btnExport.Location = '10,555'
    $btnExport.Size = '150,35'
    $btnExport.BackColor = [System.Drawing.Color]::LightGreen

    # Status
    $statusLabel = New-Object System.Windows.Forms.Label
    $statusLabel.Text = "Load an image to start. Click and drag to create segments."
    $statusLabel.Location = '10,600'
    $statusLabel.Size = '360,40'
    $statusLabel.ForeColor = [System.Drawing.Color]::Blue

    # Functions
    function Snap-ToGrid($value, $gridSize) {
        if ($chkSnap.Checked) {
            return [Math]::Round($value / $gridSize) * $gridSize
        }
        return $value
    }

    function Update-ImageDisplay {
        if ($script:currentImage) {
            # Dispose previous scaled image if it exists
            if ($pictureBox.Image) {
                $oldImage = $pictureBox.Image
            }
            
            $newWidth = [int]($script:currentImage.Width * $script:imageScale)
            $newHeight = [int]($script:currentImage.Height * $script:imageScale)
            
            $scaledImage = New-Object System.Drawing.Bitmap $newWidth, $newHeight
            $g = [System.Drawing.Graphics]::FromImage($scaledImage)
            $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::NearestNeighbor
            $g.DrawImage($script:currentImage, 0, 0, $newWidth, $newHeight)
            $g.Dispose()
            
            $pictureBox.Image = $scaledImage
            
            # Dispose old image after setting new one
            if ($oldImage) {
                $oldImage.Dispose()
            }
            
            Draw-Segments
        }
    }

    function Draw-Segments {
        if (-not $script:currentImage) { return }
        
        # Always start from the clean scaled image, not the current pictureBox.Image
        # Get the clean scaled image dimensions
        $newWidth = [int]($script:currentImage.Width * $script:imageScale)
        $newHeight = [int]($script:currentImage.Height * $script:imageScale)
        
        # Dispose previous overlay if it exists
        $oldImage = $pictureBox.Image
        
        # Create fresh overlay from clean scaled image
        $cleanScaled = New-Object System.Drawing.Bitmap $newWidth, $newHeight
        $cleanG = [System.Drawing.Graphics]::FromImage($cleanScaled)
        $cleanG.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::NearestNeighbor
        $cleanG.DrawImage($script:currentImage, 0, 0, $newWidth, $newHeight)
        $cleanG.Dispose()
        
        # Now create overlay with segments drawn on the clean image
        $overlay = New-Object System.Drawing.Bitmap $cleanScaled.Width, $cleanScaled.Height
        $g = [System.Drawing.Graphics]::FromImage($overlay)
        $g.DrawImage($cleanScaled, 0, 0)
        $cleanScaled.Dispose()
        
        # Draw grid if enabled
        if ($chkGrid.Checked -and $script:currentImage) {
            $gridSize = [int]$txtGridSize.Value
            $scaledGridSize = $gridSize * $script:imageScale
            
            if ($scaledGridSize -gt 2) {  # Only draw grid if it's visible
                $gridPen = New-Object System.Drawing.Pen ([System.Drawing.Color]::Gray), 1
                $gridPen.DashStyle = [System.Drawing.Drawing2D.DashStyle]::Dot
                
                # Draw vertical lines
                for ($x = 0; $x -lt $overlay.Width; $x += $scaledGridSize) {
                    $g.DrawLine($gridPen, $x, 0, $x, $overlay.Height)
                }
                
                # Draw horizontal lines
                for ($y = 0; $y -lt $overlay.Height; $y += $scaledGridSize) {
                    $g.DrawLine($gridPen, 0, $y, $overlay.Width, $y)
                }
                
                $gridPen.Dispose()
            }
        }
        
        # Draw existing segments
        for ($i = 0; $i -lt $script:segments.Count; $i++) {
            $seg = $script:segments[$i]
            $rect = New-Object System.Drawing.Rectangle (
                [int]($seg.X * $script:imageScale),
                [int]($seg.Y * $script:imageScale),
                [int]($seg.Width * $script:imageScale),
                [int]($seg.Height * $script:imageScale)
            )
            
            $color = if ($i -eq $script:selectedSegment) { [System.Drawing.Color]::Red } else { [System.Drawing.Color]::Lime }
            $pen = New-Object System.Drawing.Pen $color, 2
            $g.DrawRectangle($pen, $rect)
            
            # Draw segment name
            $font = New-Object System.Drawing.Font "Arial", 10
            $brush = New-Object System.Drawing.SolidBrush $color
            $g.DrawString($seg.Name, $font, $brush, $rect.X + 2, $rect.Y + 2)
            
            $pen.Dispose()
            $font.Dispose()
            $brush.Dispose()
        }
        
        # Draw current rectangle if drawing
        if ($script:isDrawing -and $script:currentRect) {
            $scaledRect = New-Object System.Drawing.Rectangle (
                [int]($script:currentRect.X * $script:imageScale),
                [int]($script:currentRect.Y * $script:imageScale),
                [int]($script:currentRect.Width * $script:imageScale),
                [int]($script:currentRect.Height * $script:imageScale)
            )
            $pen = New-Object System.Drawing.Pen ([System.Drawing.Color]::Yellow), 2
            $pen.DashStyle = [System.Drawing.Drawing2D.DashStyle]::Dash
            $g.DrawRectangle($pen, $scaledRect)
            $pen.Dispose()
        }
        
        $g.Dispose()
        $pictureBox.Image = $overlay
        
        # Dispose the old overlay image
        if ($oldImage) {
            $oldImage.Dispose()
        }
    }

    function Update-SegmentList {
        $listSegments.Items.Clear()
        for ($i = 0; $i -lt $script:segments.Count; $i++) {
            $seg = $script:segments[$i]
            $listSegments.Items.Add("$($seg.Name) ($($seg.X),$($seg.Y) $($seg.Width)x$($seg.Height))")
        }
    }

    function Update-SegmentDetails {
        if ($script:selectedSegment -ge 0 -and $script:selectedSegment -lt $script:segments.Count) {
            $seg = $script:segments[$script:selectedSegment]
            $txtSegName.Text = $seg.Name
            $txtX.Value = $seg.X
            $txtY.Value = $seg.Y
            $txtW.Value = $seg.Width
            $txtH.Value = $seg.Height
        } else {
            $txtSegName.Text = ""
            $txtX.Value = 0
            $txtY.Value = 0
            $txtW.Value = 0
            $txtH.Value = 0
        }
    }

    # Event handlers
    $btnBrowseImage.Add_Click({
        $ofd = New-Object System.Windows.Forms.OpenFileDialog
        $ofd.Filter = "Image Files|*.png;*.jpg;*.jpeg;*.bmp;*.gif"
        if ($ofd.ShowDialog() -eq "OK") {
            try {
                if ($script:currentImage) { $script:currentImage.Dispose() }
                $script:currentImage = [System.Drawing.Bitmap]::FromFile($ofd.FileName)
                $txtImagePath.Text = $ofd.FileName
                $script:imageScale = 1.0
                $trackZoom.Value = 100
                $lblZoom.Text = "Zoom: 100%"
                # Clear any existing segments and selection when loading new image
                $script:segments = @()
                $script:selectedSegment = -1
                $listSegments.SelectedIndex = -1
                Update-SegmentList
                Update-SegmentDetails
                Update-ImageDisplay
                $statusLabel.Text = "Image loaded. Click and drag to create segments."
            }
            catch {
                [System.Windows.Forms.MessageBox]::Show("Error loading image: $($_.Exception.Message)")
            }
        }
    })

    $trackZoom.Add_ValueChanged({
        $script:imageScale = $trackZoom.Value / 100.0
        $lblZoom.Text = "Zoom: $($trackZoom.Value)%"
        Update-ImageDisplay
    })

    $pictureBox.Add_MouseDown({
        if (-not $script:currentImage) { return }
        
        $gridSize = [int]$txtGridSize.Value
        $realX = [int]($_.X / $script:imageScale)
        $realY = [int]($_.Y / $script:imageScale)
        
        # Apply grid snapping
        $realX = Snap-ToGrid $realX $gridSize
        $realY = Snap-ToGrid $realY $gridSize
        
        if ($_.Button -eq "Left") {
            $script:isDrawing = $true
            $script:startPoint = @{X=$realX; Y=$realY}
            $script:currentRect = New-Object System.Drawing.Rectangle $realX, $realY, 0, 0
        }
    })

    $pictureBox.Add_MouseMove({
        if (-not $script:currentImage -or -not $script:isDrawing) { return }
        
        $gridSize = [int]$txtGridSize.Value
        $realX = [int]($_.X / $script:imageScale)
        $realY = [int]($_.Y / $script:imageScale)
        
        # Apply grid snapping
        $realX = Snap-ToGrid $realX $gridSize
        $realY = Snap-ToGrid $realY $gridSize
        
        $x = [Math]::Min($script:startPoint.X, $realX)
        $y = [Math]::Min($script:startPoint.Y, $realY)
        $w = [Math]::Abs($realX - $script:startPoint.X)
        $h = [Math]::Abs($realY - $script:startPoint.Y)
        
        $script:currentRect = New-Object System.Drawing.Rectangle $x, $y, $w, $h
        Draw-Segments
    })

    $pictureBox.Add_MouseUp({
        if (-not $script:currentImage -or -not $script:isDrawing) { return }
        
        $script:isDrawing = $false
        
        if ($script:currentRect.Width -gt 5 -and $script:currentRect.Height -gt 5) {
            $segmentName = "Segment_$($script:segments.Count + 1)"
            $newSegment = @{
                Name = $segmentName
                X = $script:currentRect.X
                Y = $script:currentRect.Y
                Width = $script:currentRect.Width
                Height = $script:currentRect.Height
            }
            $script:segments += $newSegment
            Update-SegmentList
            $statusLabel.Text = "Segment '$segmentName' created."
        }
        
        $script:currentRect = $null
        Draw-Segments
    })

    $listSegments.Add_SelectedIndexChanged({
        $script:selectedSegment = $listSegments.SelectedIndex
        Update-SegmentDetails
        Draw-Segments
    })

    $btnUpdateSeg.Add_Click({
        if ($script:selectedSegment -ge 0 -and $script:selectedSegment -lt $script:segments.Count) {
            $script:segments[$script:selectedSegment] = @{
                Name = $txtSegName.Text
                X = [int]$txtX.Value
                Y = [int]$txtY.Value
                Width = [int]$txtW.Value
                Height = [int]$txtH.Value
            }
            Update-SegmentList
            Draw-Segments
            $statusLabel.Text = "Segment updated."
        }
    })

    $btnDeleteSeg.Add_Click({
        if ($script:selectedSegment -ge 0 -and $script:selectedSegment -lt $script:segments.Count) {
            $segName = $script:segments[$script:selectedSegment].Name
            $script:segments = $script:segments | Where-Object { $_ -ne $script:segments[$script:selectedSegment] }
            $script:selectedSegment = -1
            $listSegments.SelectedIndex = -1
            Update-SegmentList
            Update-SegmentDetails
            Draw-Segments
            $statusLabel.Text = "Segment '$segName' deleted."
        }
    })

    $btnClearAll.Add_Click({
        $result = [System.Windows.Forms.MessageBox]::Show("Clear all segments?", "Confirm", "YesNo")
        if ($result -eq "Yes") {
            $script:segments = @()
            $script:selectedSegment = -1
            $listSegments.SelectedIndex = -1
            Update-SegmentList
            Update-SegmentDetails
            Draw-Segments
            $statusLabel.Text = "All segments cleared."
        }
    })

    $btnLoadSegments.Add_Click({
        $ofd = New-Object System.Windows.Forms.OpenFileDialog
        $ofd.Filter = "JSON Files|*.json"
        if ($ofd.ShowDialog() -eq "OK") {
            try {
                $json = Get-Content $ofd.FileName -Raw | ConvertFrom-Json
                $script:segments = @()
                foreach ($seg in $json.segments) {
                    $script:segments += @{
                        Name = $seg.Name
                        X = [int]$seg.X
                        Y = [int]$seg.Y
                        Width = [int]$seg.Width
                        Height = [int]$seg.Height
                    }
                }
                $script:selectedSegment = -1
                $listSegments.SelectedIndex = -1
                Update-SegmentList
                Update-SegmentDetails
                Draw-Segments
                $statusLabel.Text = "Segments loaded from $($ofd.FileName)"
            }
            catch {
                [System.Windows.Forms.MessageBox]::Show("Error loading segments: $($_.Exception.Message)")
            }
        }
    })

    $btnSaveSegments.Add_Click({
        if ($script:segments.Count -eq 0) {
            [System.Windows.Forms.MessageBox]::Show("No segments to save.")
            return
        }
        
        $sfd = New-Object System.Windows.Forms.SaveFileDialog
        $sfd.Filter = "JSON Files|*.json"
        $sfd.DefaultExt = "json"
        if ($sfd.ShowDialog() -eq "OK") {
            try {
                $data = @{
                    image_width = if ($script:currentImage) { $script:currentImage.Width } else { 0 }
                    image_height = if ($script:currentImage) { $script:currentImage.Height } else { 0 }
                    segments = $script:segments
                }
                $data | ConvertTo-Json -Depth 3 | Set-Content $sfd.FileName
                $statusLabel.Text = "Segments saved to $($sfd.FileName)"
            }
            catch {
                [System.Windows.Forms.MessageBox]::Show("Error saving segments: $($_.Exception.Message)")
            }
        }
    })

    $btnBrowseExport.Add_Click({
        $fbd = New-Object System.Windows.Forms.FolderBrowserDialog
        if ($fbd.ShowDialog() -eq "OK") {
            $txtExportPath.Text = $fbd.SelectedPath
        }
    })

    $btnExport.Add_Click({
        if (-not $script:currentImage) {
            [System.Windows.Forms.MessageBox]::Show("No image loaded.")
            return
        }
        if ($script:segments.Count -eq 0) {
            [System.Windows.Forms.MessageBox]::Show("No segments defined.")
            return
        }
        if (-not $txtExportPath.Text -or -not (Test-Path $txtExportPath.Text)) {
            [System.Windows.Forms.MessageBox]::Show("Invalid export directory.")
            return
        }

        try {
            $exported = 0
            foreach ($seg in $script:segments) {
                # Validate segment bounds
                $x = [Math]::Max(0, [Math]::Min($seg.X, $script:currentImage.Width - 1))
                $y = [Math]::Max(0, [Math]::Min($seg.Y, $script:currentImage.Height - 1))
                $w = [Math]::Max(1, [Math]::Min($seg.Width, $script:currentImage.Width - $x))
                $h = [Math]::Max(1, [Math]::Min($seg.Height, $script:currentImage.Height - $y))
                
                if ($w -le 0 -or $h -le 0) { continue }
                
                $segmentBitmap = New-Object System.Drawing.Bitmap $w, $h
                $g = [System.Drawing.Graphics]::FromImage($segmentBitmap)
                $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::NearestNeighbor
                
                $srcRect = New-Object System.Drawing.Rectangle $x, $y, $w, $h
                $destRect = New-Object System.Drawing.Rectangle 0, 0, $w, $h
                $g.DrawImage($script:currentImage, $destRect, $srcRect, [System.Drawing.GraphicsUnit]::Pixel)
                $g.Dispose()
                
                $fileName = "$($seg.Name).png"
                $filePath = Join-Path $txtExportPath.Text $fileName
                
                # Handle file conflicts
                $counter = 1
                while (Test-Path $filePath) {
                    $fileName = "$($seg.Name)_$counter.png"
                    $filePath = Join-Path $txtExportPath.Text $fileName
                    $counter++
                }
                
                $segmentBitmap.Save($filePath, [System.Drawing.Imaging.ImageFormat]::Png)
                $segmentBitmap.Dispose()
                $exported++
            }
            
            $statusLabel.Text = "Exported $exported segments to $($txtExportPath.Text)"
            [System.Windows.Forms.MessageBox]::Show("Successfully exported $exported segments!")
        }
        catch {
            [System.Windows.Forms.MessageBox]::Show("Error exporting segments: $($_.Exception.Message)")
        }
    })

    # Layout
    $imagePanel.Controls.Add($pictureBox)
    $splitContainer.Panel1.Controls.Add($imagePanel)
    
    $controlPanel.Controls.AddRange(@(
        $lblFile, $txtImagePath, $btnBrowseImage,
        $lblZoom, $trackZoom, $chkGrid, $lblGridSize, $txtGridSize, $chkSnap,
        $lblSegments, $listSegments,
        $lblSegDetails, $lblName, $txtSegName,
        $lblCoords, $txtX, $lblY, $txtY, $lblW, $txtW, $lblH, $txtH,
        $btnUpdateSeg, $btnDeleteSeg, $btnClearAll,
        $btnLoadSegments, $btnSaveSegments,
        $lblExport, $txtExportPath, $btnBrowseExport, $btnExport,
        $statusLabel
    ))
    $splitContainer.Panel2.Controls.Add($controlPanel)
    
    $form.Controls.Add($splitContainer)
    
    # Show form
    $form.Add_FormClosing({
        # Clean up all resources before closing
        if ($pictureBox.Image) { 
            $pictureBox.Image.Dispose() 
            $pictureBox.Image = $null
        }
        if ($script:currentImage) { 
            $script:currentImage.Dispose() 
            $script:currentImage = $null
        }
        # Force garbage collection to help with cleanup
        [System.GC]::Collect()
        [System.GC]::WaitForPendingFinalizers()
    })
    
    [void]$form.ShowDialog()
}

Show-ImageSlicerUI