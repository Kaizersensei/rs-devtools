Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

# ===== CONFIG - adjust to your project =====
$ProjectRoot = "C:\GameProject"     # <-- set to your Godot project folder
$IconDir = Join-Path $ProjectRoot "editor\icons"   # 14 skill icon PNGs named exactly as in $skills list
# ==========================================

function New-LabelValueRow {
    param (
        [string]$Label,
        [object]$InputControl,
        [int]$Y,
        [int]$LabelWidth = 150,
        [int]$InputWidth = 200
    )

    $lbl = New-Object System.Windows.Forms.Label
    $lbl.Text = $Label
    $lbl.AutoSize = $true
    $lbl.Left = 10
    $lbl.Top = $Y + 4

    $InputControl.Left = $LabelWidth + 20
    $InputControl.Top = $Y
    $InputControl.Width = $InputWidth

    return @($lbl, $InputControl)
}

# Utility: convert res://path to disk path (best-effort)
function Resolve-ResPathToDisk {
    param([string]$resPath, [string]$projectRoot)
    if (-not $resPath) { return $null }
    # remove surrounding quotes if present
    $rp = $resPath.Trim()
    $rp = $rp.Trim('"')
    $rp = $rp.Trim("'")
    if ($rp -like "res://*") {
        # map to project root
        $rel = $rp.Substring(7) # remove res://
        # replace forward slashes with backslashes for Windows file system
        $rel = $rel -replace '/','\'
        $candidate = Join-Path $projectRoot $rel
        if (Test-Path $candidate) { return $candidate }
        # fallback: search for filename inside project
        $fname = [System.IO.Path]::GetFileName($rel)
        if ($fname) {
            $found = Get-ChildItem -Path $projectRoot -Recurse -File -ErrorAction SilentlyContinue |
                     Where-Object { $_.Name -ieq $fname } |
                     Select-Object -First 1
            if ($found) { return $found.FullName }
        }
        return $null
    } else {
        # maybe it's already a disk path
        if (Test-Path $rp) { return $rp }
        return $null
    }
}

# MAIN FORM
$form = New-Object System.Windows.Forms.Form
$form.Text = "Densetsu Character Editor — Preview & Fields"
$form.Width = 1200
$form.Height = 850
$form.StartPosition = "CenterScreen"

# PREVIEW PANEL (left)
$previewPanel = New-Object System.Windows.Forms.Panel
$previewPanel.Width = 360
$previewPanel.Height = 420
$previewPanel.Left = 10
$previewPanel.Top = 10
$previewPanel.BorderStyle = 'FixedSingle'
$form.Controls.Add($previewPanel)

$pictureBox = New-Object System.Windows.Forms.PictureBox
$pictureBox.Width = 280
$pictureBox.Height = 280
$pictureBox.Left = 40
$pictureBox.Top = 10
$pictureBox.SizeMode = 'Zoom'
$previewPanel.Controls.Add($pictureBox)

# Animation controls
$btnPrevAnim = New-Object System.Windows.Forms.Button
$btnPrevAnim.Text = "< Prev"
$btnPrevAnim.Left = 20
$btnPrevAnim.Top = 310
$btnPrevAnim.Width = 90
$previewPanel.Controls.Add($btnPrevAnim)

$btnNextAnim = New-Object System.Windows.Forms.Button
$btnNextAnim.Text = "Next >"
$btnNextAnim.Left = 250
$btnNextAnim.Top = 310
$btnNextAnim.Width = 90
$previewPanel.Controls.Add($btnNextAnim)

$chkLoop = New-Object System.Windows.Forms.CheckBox
$chkLoop.Text = "Loop"
$chkLoop.Left = 150
$chkLoop.Top = 350
$chkLoop.Checked = $true
$previewPanel.Controls.Add($chkLoop)

# File picker
$btnPickFile = New-Object System.Windows.Forms.Button
$btnPickFile.Text = "Open .tscn / .tres"
$btnPickFile.Left = 110
$btnPickFile.Top = 380
$btnPickFile.Width = 140
$previewPanel.Controls.Add($btnPickFile)

# Right-side: Character Info panel (two-column rows)
$infoPanel = New-Object System.Windows.Forms.Panel
$infoPanel.Left = 380
$infoPanel.Top = 10
$infoPanel.Width = 420
$infoPanel.Height = 350
$infoPanel.BorderStyle = 'FixedSingle'
$form.Controls.Add($infoPanel)

$rows = @(
    ("Name", (New-Object System.Windows.Forms.TextBox)),
    ("Age", (New-Object System.Windows.Forms.NumericUpDown)),
    ("Species", (New-Object System.Windows.Forms.ComboBox)),
    ("Occupation", (New-Object System.Windows.Forms.TextBox)),
    ("Origin", (New-Object System.Windows.Forms.TextBox)),
    ("Location", (New-Object System.Windows.Forms.TextBox)),
    ("Type", (New-Object System.Windows.Forms.ComboBox)),
    ("Role", (New-Object System.Windows.Forms.ComboBox)),
    ("Faction", (New-Object System.Windows.Forms.ComboBox))
)

$y = 10
foreach ($row in $rows) {
    $controls = New-LabelValueRow -Label $row[0] -InputControl $row[1] -Y $y
    $controls | ForEach-Object { $infoPanel.Controls.Add($_) }
    $y += 30
}

# Base Stats panel (to the right of info or below depending on space)
$statsPanel = New-Object System.Windows.Forms.Panel
$statsPanel.Left = 820
$statsPanel.Top = 10
$statsPanel.Width = 350
$statsPanel.Height = 350
$statsPanel.BorderStyle = 'FixedSingle'
$form.Controls.Add($statsPanel)

$statsRows = @(
    ("Level", (New-Object System.Windows.Forms.NumericUpDown)),
    ("HP Max", (New-Object System.Windows.Forms.NumericUpDown)),
    ("MP Max", (New-Object System.Windows.Forms.NumericUpDown)),
    ("Strength", (New-Object System.Windows.Forms.NumericUpDown)),
    ("Defense", (New-Object System.Windows.Forms.NumericUpDown)),
    ("Agility", (New-Object System.Windows.Forms.NumericUpDown)),
    ("Intellig.", (New-Object System.Windows.Forms.NumericUpDown)),
    ("Luck", (New-Object System.Windows.Forms.NumericUpDown)),
    ("XP Value", (New-Object System.Windows.Forms.TextBox))
)

$y = 10
foreach ($row in $statsRows) {
    # set sensible defaults for numeric fields
    if ($row[1] -is [System.Windows.Forms.NumericUpDown]) {
        $row[1].Minimum = 0
        $row[1].Maximum = 9999
    }
    $controls = New-LabelValueRow -Label $row[0] -InputControl $row[1] -Y $y -LabelWidth 120 -InputWidth 180
    $controls | ForEach-Object { $statsPanel.Controls.Add($_) }
    $y += 30
}

# Skills Panel (bottom)
$skillsPanel = New-Object System.Windows.Forms.Panel
$skillsPanel.Left = 10
$skillsPanel.Top = 440
$skillsPanel.Width = 1160
$skillsPanel.Height = 160
$skillsPanel.BorderStyle = 'FixedSingle'
$form.Controls.Add($skillsPanel)

$skills = @(
    "Unarmed","Armed","Ranged","Finesse","Stealth",
    "Earth","Water","Wind","Fire","Light","Dark","Thunder","Gaea","Timespace"
)

$x = 10
foreach ($skill in $skills) {
    $iconPath = Join-Path $IconDir ("$skill.png")
    if (Test-Path $iconPath) {
        $iconBox = New-Object System.Windows.Forms.PictureBox
        $iconBox.Image = [System.Drawing.Image]::FromFile($iconPath)
        $iconBox.Width = 32
        $iconBox.Height = 32
        $iconBox.Left = $x
        $iconBox.Top = 8
        $iconBox.SizeMode = 'Zoom'
        $skillsPanel.Controls.Add($iconBox)
    } else {
        # placeholder rectangle if icon missing
        $placeholder = New-Object System.Windows.Forms.Label
        $placeholder.Text = "[no icon]"
        $placeholder.AutoSize = $true
        $placeholder.Left = $x
        $placeholder.Top = 8
        $skillsPanel.Controls.Add($placeholder)
    }

    $lbl = New-Object System.Windows.Forms.Label
    $lbl.Text = $skill
    $lbl.Left = $x
    $lbl.Top = 45
    $lbl.AutoSize = $true
    $skillsPanel.Controls.Add($lbl)

    $num = New-Object System.Windows.Forms.NumericUpDown
    $num.Left = $x + 5
    $num.Top = 65
    $num.Width = 50
    $num.Maximum = 10
    $skillsPanel.Controls.Add($num)

    $x += 85
}

# Function: parse .tscn/.tres to get texture path(s) and ext_resource map
function Parse-GodotSceneForTextures {
    param([string]$filePath)

    $content = Get-Content $filePath -ErrorAction Stop

    # Build ext_resource map: id -> path
    $extMap = @{}
    foreach ($line in $content) {
        if ($line -match '^\[ext_resource\s+path\s*=\s*"(.*?)"\s+type\s*=\s*"(.*?)"\s+id\s*=\s*(\d+)\]') {
            $id = $matches[3]
            $path = $matches[1]
            $type = $matches[2]
            $extMap[$id] = @{ path = $path; type = $type }
        } elseif ($line -match "^\[ext_resource\s+path\s*=\s*'(.*?)'\s+type\s*=\s*'(.*?)'\s+id\s*=\s*(\d+)\]")
 {
            $id = $matches[3]
            $path = $matches[1]
            $type = $matches[2]
            $extMap[$id] = @{ path = $path; type = $type }
        }
    }

    # 1) Try to find lines like: texture = ExtResource( 1 )
    $found = @()
    foreach ($line in $content) {
        if ($line -match 'texture\s*=\s*ExtResource\(\s*(\d+)\s*\)') {
            $id = $matches[1]
            if ($extMap.ContainsKey($id)) {
                $found += $extMap[$id].path
            }
        }
        # 2) direct res path: texture = "res://..."
        if ($line -match 'texture\s*=\s*"(res://.*?)"') {
            $found += $matches[1]
        }
        if ($line -match "texture\s*=\s*'(res://.*?)'") {
            $found += $matches[1]
        }
        # 3) preload("res://...") or load("res://...")
        if ($line -match 'preload\(\s*"(res://.*?)"\s*\)') {
            $found += $matches[1]
        }
        if ($line -match "preload\(\s*'(res://.*?)'\s*\)") {
            $found += $matches[1]
        }
        if ($line -match 'load\(\s*"(res://.*?)"\s*\)') {
            $found += $matches[1]
        }
        if ($line -match "load\(\s*'(res://.*?)'\s*\)") {
            $found += $matches[1]
        }
    }

    # unique and return
    $found = $found | Where-Object { $_ } | Select-Object -Unique
    return @{ extMap = $extMap; textures = $found; raw = $content }
}

# Button click: open file and attempt to display first found texture
$btnPickFile.Add_Click({
    $dialog = New-Object System.Windows.Forms.OpenFileDialog
    $dialog.Filter = "Godot Scenes/Resources (*.tscn;*.tres)|*.tscn;*.tres"
    $dialog.InitialDirectory = $ProjectRoot
    if ($dialog.ShowDialog() -ne 'OK') { return }

    $filePath = $dialog.FileName
    try {
        $parse = Parse-GodotSceneForTextures -filePath $filePath
    } catch {
        [System.Windows.Forms.MessageBox]::Show("Failed to read file: $filePath`n$_")
        return
    }

    # pick first texture candidate (if any)
    $texCandidates = $parse.textures
    $resolved = $null
    foreach ($t in $texCandidates) {
        $candidateDisk = Resolve-ResPathToDisk -resPath $t -projectRoot $ProjectRoot
        if ($candidateDisk) {
            $resolved = $candidateDisk
            break
        }
    }

    if (-not $resolved) {
        # try to find any image file referenced in ext_resource map (sometimes type != Texture2D)
        foreach ($kvp in $parse.extMap.GetEnumerator()) {
            $path = $kvp.Value.path
            $tryDisk = Resolve-ResPathToDisk -resPath $path -projectRoot $ProjectRoot
            if ($tryDisk) { $resolved = $tryDisk; break }
        }
    }

    if (-not $resolved) {
        # fallback: find the first PNG/JPG in project named similarly to scene (best-effort)
        $sceneName = [System.IO.Path]::GetFileNameWithoutExtension($filePath)
        $found = Get-ChildItem -Path $ProjectRoot -Recurse -Include *.png,*.jpg,*.jpeg -ErrorAction SilentlyContinue |
                 Where-Object { $_.Name -match [regex]::Escape($sceneName) } | Select-Object -First 1
        if ($found) { $resolved = $found.FullName }
    }

    if ($resolved) {
        try {
            if ($pictureBox.Image) { $pictureBox.Image.Dispose() }
            $pictureBox.Image = [System.Drawing.Image]::FromFile($resolved)
            Write-Host "Loaded texture: $resolved"
        } catch {
            [System.Windows.Forms.MessageBox]::Show("Failed to load image: $resolved`n$_")
        }
    } else {
        [System.Windows.Forms.MessageBox]::Show("No texture could be resolved from scene.`nMake sure textures are stored under the project folder and references are not packed into .res binary.")
    }

    # store parsed content on form tag for later (e.g., animations)
    $form.Tag = @{ scene = $filePath; parse = $parse; resolvedTexture = $resolved }
})

# Animation button stubs that reference stored scene
$btnPrevAnim.Add_Click({
    if ($form.Tag -and $form.Tag.scene) {
        Write-Host "Prev animation requested for scene: $($form.Tag.scene)"
        # future: parse AnimationPlayer from $form.Tag.parse.raw and step backwards
    } else {
        Write-Host "No scene loaded."
    }
})
$btnNextAnim.Add_Click({
    if ($form.Tag -and $form.Tag.scene) {
        Write-Host "Next animation requested for scene: $($form.Tag.scene)"
        # future: parse AnimationPlayer and step forwards
    } else {
        Write-Host "No scene loaded."
    }
})
$chkLoop.Add_Click({ Write-Host "Loop toggled: $($chkLoop.Checked)" })

# Show the window
$form.ShowDialog()
