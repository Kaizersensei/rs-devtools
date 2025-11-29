# Define the path to ffmpeg executable
$ffmpegPath = "D:\ffmpeg-7.1-full_build\bin\ffmpeg.exe"

# Ensure ffmpeg exists at the specified path
if (-not (Test-Path $ffmpegPath)) {
    Write-Error "ffmpeg not found at $ffmpegPath. Please check the path."
    exit
}

# Load required .NET assemblies
Add-Type -AssemblyName PresentationFramework, PresentationCore, System.Windows.Forms

# Create the main window
$form = New-Object System.Windows.Forms.Form
$form.Text = "GIF Processor"
$form.Width = 500
$form.Height = 300
$form.StartPosition = "CenterScreen"

# File Selector
$fileLabel = New-Object System.Windows.Forms.Label
$fileLabel.Text = "Select a GIF File:"
$fileLabel.AutoSize = $true
$fileLabel.Top = 20
$fileLabel.Left = 10
$form.Controls.Add($fileLabel)

$fileTextBox = New-Object System.Windows.Forms.TextBox
$fileTextBox.Width = 350
$fileTextBox.Top = 40
$fileTextBox.Left = 10
$fileTextBox.ReadOnly = $true
$form.Controls.Add($fileTextBox)

$fileButton = New-Object System.Windows.Forms.Button
$fileButton.Text = "Browse"
$fileButton.Top = 40
$fileButton.Left = 370
$fileButton.Add_Click({
    $dialog = New-Object System.Windows.Forms.OpenFileDialog
    $dialog.Filter = "GIF Files (*.gif)|*.gif"
    if ($dialog.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
        $fileTextBox.Text = $dialog.FileName
    }
})
$form.Controls.Add($fileButton)

# Folder Selector
$folderLabel = New-Object System.Windows.Forms.Label
$folderLabel.Text = "Select a GIF Folder:"
$folderLabel.AutoSize = $true
$folderLabel.Top = 80
$folderLabel.Left = 10
$form.Controls.Add($folderLabel)

$folderTextBox = New-Object System.Windows.Forms.TextBox
$folderTextBox.Width = 350
$folderTextBox.Top = 100
$folderTextBox.Left = 10
$folderTextBox.ReadOnly = $true
$form.Controls.Add($folderTextBox)

$folderButton = New-Object System.Windows.Forms.Button
$folderButton.Text = "Browse"
$folderButton.Top = 100
$folderButton.Left = 370
$folderButton.Add_Click({
    $dialog = New-Object System.Windows.Forms.FolderBrowserDialog
    if ($dialog.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
        $folderTextBox.Text = $dialog.SelectedPath
    }
})
$form.Controls.Add($folderButton)

# Output Folder Selector
$outputLabel = New-Object System.Windows.Forms.Label
$outputLabel.Text = "Select Output Folder:"
$outputLabel.AutoSize = $true
$outputLabel.Top = 140
$outputLabel.Left = 10
$form.Controls.Add($outputLabel)

$outputTextBox = New-Object System.Windows.Forms.TextBox
$outputTextBox.Width = 350
$outputTextBox.Top = 160
$outputTextBox.Left = 10
$outputTextBox.ReadOnly = $true
$form.Controls.Add($outputTextBox)

$outputButton = New-Object System.Windows.Forms.Button
$outputButton.Text = "Browse"
$outputButton.Top = 160
$outputButton.Left = 370
$outputButton.Add_Click({
    $dialog = New-Object System.Windows.Forms.FolderBrowserDialog
    if ($dialog.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
        $outputTextBox.Text = $dialog.SelectedPath
    }
})
$form.Controls.Add($outputButton)

# Convert to MP4 Checkbox
$mp4Checkbox = New-Object System.Windows.Forms.CheckBox
$mp4Checkbox.Text = "Convert to Lossless MP4"
$mp4Checkbox.Top = 200
$mp4Checkbox.Left = 10
$form.Controls.Add($mp4Checkbox)

# Start Button
$startButton = New-Object System.Windows.Forms.Button
$startButton.Text = "Start"
$startButton.Top = 240
$startButton.Left = 370
$startButton.Add_Click({
    $file = $fileTextBox.Text
    $folder = $folderTextBox.Text
    $outputBase = $outputTextBox.Text
    $convertToMp4 = $mp4Checkbox.Checked

    if (-not $outputBase) {
        [System.Windows.Forms.MessageBox]::Show("Please select an output folder.", "Error", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Error)
        return
    }

    if ($file) {
        # Process a single file
        Process-Gif -InputPath $file -OutputBase $outputBase -ConvertToMp4 $convertToMp4
    } elseif ($folder) {
        # Process all GIFs in the folder recursively
        Get-ChildItem -Path $folder -Recurse -Filter *.gif | ForEach-Object {
            Process-Gif -InputPath $_.FullName -OutputBase $outputBase -ConvertToMp4 $convertToMp4
        }
    } else {
        [System.Windows.Forms.MessageBox]::Show("Please select a file or folder to process.", "Error", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Error)
    }
})
$form.Controls.Add($startButton)

# Function to process a single GIF
function Process-Gif {
    param (
        [string]$InputPath,
        [string]$OutputBase,
        [bool]$ConvertToMp4
    )

    # Generate a relative path for the input file
    $relativePath = (Get-Item $InputPath).FullName.Substring((Get-Item $folderTextBox.Text).FullName.Length).TrimStart("\")
    $outputFolder = Join-Path $OutputBase (Split-Path $relativePath -Parent)
    New-Item -ItemType Directory -Force -Path $outputFolder | Out-Null

    # Generate the output file name based on the input GIF filename
    $fileNameBase = [System.IO.Path]::GetFileNameWithoutExtension($InputPath)

    if ($ConvertToMp4) {
        # Create the MP4 output file with the correct name
        $outputFile = Join-Path $outputFolder "$fileNameBase.mp4"
        & $ffmpegPath -i $InputPath -c:v libx264 -preset ultrafast -crf 0 $outputFile
    } else {
        # Generate PNG frames if MP4 conversion is not selected
        $outputPattern = Join-Path $outputFolder "frame_%04d.png"
        & $ffmpegPath -i $InputPath $outputPattern
    }
}

# Show the form
$form.ShowDialog()
