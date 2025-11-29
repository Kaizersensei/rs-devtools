# Load Windows Forms assembly
Add-Type -AssemblyName System.Windows.Forms

# Function to create a folder selection dialog
function Select-Folder {
    param (
        [string]$Description = "Select a folder:"
    )

    $folderBrowser = New-Object System.Windows.Forms.FolderBrowserDialog
    $folderBrowser.Description = $Description
    $folderBrowser.ShowNewFolderButton = $true

    if ($folderBrowser.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
        return $folderBrowser.SelectedPath
    } else {
        Write-Host "Folder selection canceled." -ForegroundColor Yellow
        exit
    }
}

# Main script logic
[void][System.Reflection.Assembly]::LoadWithPartialName("System.Windows.Forms")

# Show folder selection dialog for audio files
$audioDir = Select-Folder -Description "Select the folder containing audio files:"
if (-not $audioDir) {
    Write-Output "No folder selected. Exiting script."
    exit
}

# Show folder selection dialog for invalid files
$invalidDir = Select-Folder -Description "Select the folder where invalid files should be moved:"
if (-not $invalidDir) {
    Write-Output "No folder selected for invalid files. Exiting script."
    exit
}

# Full path to the FFmpeg executable
$ffmpegPath = "C:\tools\ffmpeg-7.1-full_build\bin\ffmpeg.exe"

# Log file to record results
$logFile = "${audioDir}\InvalidFiles.log"
New-Item -Path $logFile -ItemType File -Force | Out-Null

# Get all audio files (adjust extensions as needed)
$audioFiles = Get-ChildItem -Path $audioDir -Recurse -File -Include *.mp3, *.wav, *.flac, *.ogg

# Iterate through files and validate
foreach ($file in $audioFiles) {
    $filePath = $file.FullName
    # Use FFmpeg to decode the file (without actually processing it)
    $ffmpegOutput = & $ffmpegPath -v error -i $filePath -f null - 2>&1

    if ($ffmpegOutput) {
        # If there's output, the file is likely invalid
        Write-Output "Invalid file detected: $filePath"
        Add-Content -Path $logFile -Value $filePath

        # Move invalid files to the selected folder
        $destinationPath = Join-Path -Path $invalidDir -ChildPath $file.Name
        Move-Item -Path $filePath -Destination $destinationPath -Force
    }
}
Write-Output "Validation complete. See log: $logFile"
