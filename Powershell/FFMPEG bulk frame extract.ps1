Add-Type -AssemblyName System.Windows.Forms

# --- Helper: Allow paths longer than 260 characters ---
function Convert-ToLongPath($path) {
    if ([string]::IsNullOrWhiteSpace($path)) { return $path }
    $fullPath = [System.IO.Path]::GetFullPath($path)
    if ($fullPath -notmatch '^\\\\\?\\') {
        if ($fullPath.StartsWith("\\\\")) {
            # Network path
            return "\\?\UNC\" + $fullPath.Substring(2)
        } else {
            return "\\?\" + $fullPath
        }
    }
    return $fullPath
}

# --- UI SETUP ---
$form = New-Object System.Windows.Forms.Form
$form.Text = "FFMPEG Frame Extraction Tool"
$form.Size = New-Object System.Drawing.Size(500, 250)
$form.StartPosition = "CenterScreen"

# Source folder label and textbox
$lblSource = New-Object System.Windows.Forms.Label
$lblSource.Text = "Source Folder:"
$lblSource.Location = New-Object System.Drawing.Point(10, 20)
$lblSource.Size = New-Object System.Drawing.Size(100, 20)
$form.Controls.Add($lblSource)

$txtSource = New-Object System.Windows.Forms.TextBox
$txtSource.Location = New-Object System.Drawing.Point(120, 20)
$txtSource.Size = New-Object System.Drawing.Size(250, 20)
$form.Controls.Add($txtSource)

$btnSource = New-Object System.Windows.Forms.Button
$btnSource.Text = "Browse"
$btnSource.Location = New-Object System.Drawing.Point(380, 18)
$btnSource.Size = New-Object System.Drawing.Size(75, 25)
$form.Controls.Add($btnSource)

# Destination folder label and textbox
$lblDest = New-Object System.Windows.Forms.Label
$lblDest.Text = "Destination Folder:"
$lblDest.Location = New-Object System.Drawing.Point(10, 60)
$lblDest.Size = New-Object System.Drawing.Size(100, 20)
$form.Controls.Add($lblDest)

$txtDest = New-Object System.Windows.Forms.TextBox
$txtDest.Location = New-Object System.Drawing.Point(120, 60)
$txtDest.Size = New-Object System.Drawing.Size(250, 20)
$form.Controls.Add($txtDest)

$btnDest = New-Object System.Windows.Forms.Button
$btnDest.Text = "Browse"
$btnDest.Location = New-Object System.Drawing.Point(380, 58)
$btnDest.Size = New-Object System.Drawing.Size(75, 25)
$form.Controls.Add($btnDest)

# FPS label and textbox
$lblFPS = New-Object System.Windows.Forms.Label
$lblFPS.Text = "Frames Per Second (FPS):"
$lblFPS.Location = New-Object System.Drawing.Point(10, 100)
$lblFPS.Size = New-Object System.Drawing.Size(150, 20)
$form.Controls.Add($lblFPS)

$txtFPS = New-Object System.Windows.Forms.TextBox
$txtFPS.Location = New-Object System.Drawing.Point(170, 100)
$txtFPS.Size = New-Object System.Drawing.Size(80, 20)
$form.Controls.Add($txtFPS)

# Start button
$btnStart = New-Object System.Windows.Forms.Button
$btnStart.Text = "Start"
$btnStart.Location = New-Object System.Drawing.Point(200, 150)
$btnStart.Size = New-Object System.Drawing.Size(100, 30)
$form.Controls.Add($btnStart)

# Folder Browser Dialog
$folderBrowser = New-Object System.Windows.Forms.FolderBrowserDialog

# Browse button events
$btnSource.Add_Click({
    if ($folderBrowser.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
        $txtSource.Text = $folderBrowser.SelectedPath
    }
})

$btnDest.Add_Click({
    if ($folderBrowser.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
        $txtDest.Text = $folderBrowser.SelectedPath
    }
})

# --- START BUTTON EVENT ---
$btnStart.Add_Click({
    $sourceFolder = $txtSource.Text
    $destFolder = $txtDest.Text
    $fps = $txtFPS.Text

    # Validate inputs
    if (-not (Test-Path $sourceFolder)) {
        [System.Windows.Forms.MessageBox]::Show("Please select a valid source folder.", "Error")
        return
    }
    if (-not (Test-Path $destFolder)) {
        [System.Windows.Forms.MessageBox]::Show("Please select a valid destination folder.", "Error")
        return
    }
    if (-not ([int]::TryParse($fps, [ref]0)) -or [int]$fps -le 0) {
        [System.Windows.Forms.MessageBox]::Show("Please enter a valid positive number for FPS.", "Error")
        return
    }

    # Ensure output folder exists
    if (-not (Test-Path $destFolder)) {
        New-Item -ItemType Directory -Path $destFolder | Out-Null
    }

    [System.Windows.Forms.MessageBox]::Show("Processing started. This may take some time.", "Info")

    # Recursive processing
    Get-ChildItem -Path $sourceFolder -Recurse -Include *.mp4, *.mkv, *.avi, *.mov | ForEach-Object {
        $video = $_.FullName
        $relativePath = $video.Substring($sourceFolder.Length).TrimStart("\")
        $relativeOutputFolder = Join-Path $destFolder ([System.IO.Path]::GetDirectoryName($relativePath))

        if (-not (Test-Path $relativeOutputFolder)) {
            New-Item -ItemType Directory -Path $relativeOutputFolder | Out-Null
        }

        # Build output filename pattern
        $outputPattern = Join-Path $relativeOutputFolder ([System.IO.Path]::GetFileNameWithoutExtension($video) + "_frame_%04d.jpg")
        $outputPattern = $outputPattern -replace ' ', '_'

        # --- LONG PATH SUPPORT ---
        $ffmpegPath = "D:\ffmpeg-7.1-full_build\bin\ffmpeg.exe"
        $ffmpegPathLong = Convert-ToLongPath $ffmpegPath
        $videoLong = Convert-ToLongPath $video
        $outputPatternLong = Convert-ToLongPath $outputPattern

        # Debugging output
        Write-Host "Video: $videoLong"
        Write-Host "Output Pattern: $outputPatternLong"

        # Execute FFmpeg safely
        try {
            & $ffmpegPathLong -i $videoLong -vf "fps=$fps" -q:v 2 $outputPatternLong
        } catch {
            Write-Host "Error executing FFmpeg command: $_"
        }
    }

    [System.Windows.Forms.MessageBox]::Show("Processing complete. Extracted frames are saved in $destFolder", "Info")
})

$form.ShowDialog()
