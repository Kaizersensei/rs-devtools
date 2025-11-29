# Requires: FFmpeg path specified in script

$ffmpegPath = "C:\Path\To\ffmpeg.exe"

Add-Type -AssemblyName System.Windows.Forms

# Create main form
$form = New-Object System.Windows.Forms.Form
$form.Text = "FFmpeg Media Repair Tool"
$form.Size = New-Object System.Drawing.Size(500, 400)
$form.StartPosition = "CenterScreen"

# Labels and Controls
$inputLabel = New-Object System.Windows.Forms.Label
$inputLabel.Text = "Select Input Folder or File:"
$inputLabel.Location = New-Object System.Drawing.Point(10, 20)
$inputLabel.Size = New-Object System.Drawing.Size(200, 20)
$form.Controls.Add($inputLabel)

$inputBox = New-Object System.Windows.Forms.TextBox
$inputBox.Location = New-Object System.Drawing.Point(10, 50)
$inputBox.Size = New-Object System.Drawing.Size(350, 20)
$form.Controls.Add($inputBox)

$inputButton = New-Object System.Windows.Forms.Button
$inputButton.Text = "Browse"
$inputButton.Location = New-Object System.Drawing.Point(370, 48)
$form.Controls.Add($inputButton)

$outputLabel = New-Object System.Windows.Forms.Label
$outputLabel.Text = "Select Output Folder:"
$outputLabel.Location = New-Object System.Drawing.Point(10, 90)
$outputLabel.Size = New-Object System.Drawing.Size(200, 20)
$form.Controls.Add($outputLabel)

$outputBox = New-Object System.Windows.Forms.TextBox
$outputBox.Location = New-Object System.Drawing.Point(10, 120)
$outputBox.Size = New-Object System.Drawing.Size(350, 20)
$form.Controls.Add($outputBox)

$outputButton = New-Object System.Windows.Forms.Button
$outputButton.Text = "Browse"
$outputButton.Location = New-Object System.Drawing.Point(370, 118)
$form.Controls.Add($outputButton)

# Options Dropdown
$optionLabel = New-Object System.Windows.Forms.Label
$optionLabel.Text = "Select Repair Option:"
$optionLabel.Location = New-Object System.Drawing.Point(10, 160)
$form.Controls.Add($optionLabel)

$options = @(
    "Re-encode File - Recompress to fix corruption.",
    "Fix MP4 Metadata - Repair metadata for playback.",
    "Fix Sync Issues - Adjust audio-video timing.",
    "Remove Bad Frames - Skip unreadable frames.",
    "Extract Usable Data - Salvage playable segments.",
    "Convert AVI to MP4 - Reformat for compatibility."
)

$optionBox = New-Object System.Windows.Forms.ComboBox
$optionBox.Location = New-Object System.Drawing.Point(10, 190)
$optionBox.Size = New-Object System.Drawing.Size(300, 20)
$optionBox.DataSource = $options
$form.Controls.Add($optionBox)

# Process Button
$processButton = New-Object System.Windows.Forms.Button
$processButton.Text = "Process Files"
$processButton.Location = New-Object System.Drawing.Point(10, 230)
$form.Controls.Add($processButton)

# Folder and File Dialogs
$folderDialog = New-Object System.Windows.Forms.FolderBrowserDialog
$fileDialog = New-Object System.Windows.Forms.OpenFileDialog
$fileDialog.Filter = "Media Files|*.mp4;*.avi;*.mov;*.mkv;*.mp3;*.wav"
$fileDialog.Multiselect = $true

# Browse Input Button Action
$inputButton.Add_Click({
    $result = $fileDialog.ShowDialog()
    if ($result -eq [System.Windows.Forms.DialogResult]::OK) {
        $inputBox.Text = ($fileDialog.FileNames -join ", ")
    }
})

# Browse Output Button Action
$outputButton.Add_Click({
    $result = $folderDialog.ShowDialog()
    if ($result -eq [System.Windows.Forms.DialogResult]::OK) {
        $outputBox.Text = $folderDialog.SelectedPath
    }
})

# Process Button Action
$processButton.Add_Click({
    $inputs = $inputBox.Text -split ", "
    $outputFolder = $outputBox.Text
    $option = $optionBox.SelectedItem

    foreach ($input in $inputs) {
        $outputFile = Join-Path -Path $outputFolder -ChildPath (Split-Path -Path $input -Leaf)

        switch ($option) {
            "Re-encode File - Recompress to fix corruption." {
                Start-Process -NoNewWindow -FilePath $ffmpegPath -ArgumentList "-i `"$input`" -preset fast `"$outputFile`""
            }
            "Fix MP4 Metadata - Repair metadata for playback." {
                Start-Process -NoNewWindow -FilePath $ffmpegPath -ArgumentList "-i `"$input`" -movflags faststart -c copy `"$outputFile`""
            }
            "Fix Sync Issues - Adjust audio-video timing." {
                Start-Process -NoNewWindow -FilePath $ffmpegPath -ArgumentList "-i `"$input`" -itsoffset 0.5 -i `"$input`" -map 0:v -map 1:a -c copy `"$outputFile`""
            }
            "Remove Bad Frames - Skip unreadable frames." {
                Start-Process -NoNewWindow -FilePath $ffmpegPath -ArgumentList "-err_detect ignore_err -i `"$input`" -c copy `"$outputFile`""
            }
            "Extract Usable Data - Salvage playable segments." {
                Start-Process -NoNewWindow -FilePath $ffmpegPath -ArgumentList "-i `"$input`" -c copy -bsf:a aac_adtstoasc `"$outputFile`""
            }
            "Convert AVI to MP4 - Reformat for compatibility." {
                Start-Process -NoNewWindow -FilePath $ffmpegPath -ArgumentList "-i `"$input`" -c:v libx264 -crf 23 -preset fast -c:a aac -b:a 128k `"$outputFile`""
            }
        }
    }

    [System.Windows.Forms.MessageBox]::Show("Processing Complete!")
})

# Show Form
$form.ShowDialog()
