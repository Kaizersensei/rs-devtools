# Ask the user for the target folder
$folder = Read-Host "Enter the folder path"

# Ensure the folder exists
if (!(Test-Path $folder)) {
    Write-Host "Folder not found!" -ForegroundColor Red
    exit
}

# Ask for the deletion step rate
$step = Read-Host "Delete every Nth file (minimum 2)"
if ([int]$step -lt 2) {
    Write-Host "Step rate must be at least 2." -ForegroundColor Yellow
    exit
}

# Get all files (non-recursive)
$files = Get-ChildItem -Path $folder -File | Sort-Object Name

# Confirm action
Write-Host "Found $($files.Count) files. Will delete every $step-th file."
$confirm = Read-Host "Proceed? (y/n)"
if ($confirm -ne 'y') {
    Write-Host "Cancelled."
    exit
}

# Delete every Nth file
for ($i = $step - 1; $i -lt $files.Count; $i += $step) {
    $file = $files[$i]
    try {
        Remove-Item $file.FullName -Force
        Write-Host "Deleted: $($file.Name)" -ForegroundColor Red
    } catch {
        Write-Host "Failed to delete: $($file.Name)" -ForegroundColor Yellow
    }
}

Write-Host "Done!"
