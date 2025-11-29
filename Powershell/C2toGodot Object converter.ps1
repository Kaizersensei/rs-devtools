# Convert-C2Objects-GUI.ps1
# GUI wrapper for Construct 2 to Godot Object Converter

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

#region Core Conversion Functions

function Get-C2ProjectDirectory {
    param([string]$CaprojPath)
    return Split-Path -Parent $CaprojPath
}

function Ensure-GodotDirectories {
    param([string]$GodotPath)
    
    $dirs = @(
        'assets/sprites',
        'assets/tilesets', 
        'assets/textures',
        'assets/fonts',
        'scenes/objects',
        'resources/sprite_frames',
        'DEFERRED_LOGIC'
    )
    
    foreach ($dir in $dirs) {
        $fullPath = Join-Path $GodotPath $dir
        if (-not (Test-Path $fullPath)) {
            New-Item -ItemType Directory -Path $fullPath -Force | Out-Null
            Write-Log "Created: $dir" "Green"
        }
    }
}

function Get-C2ObjectType {
    param([string]$PluginId)
    
    $typeMap = @{
        'Sprite' = 'Sprite'
        'TiledBg' = 'TiledBackground'
        '9patch' = 'NinePatch'
        'skwp_ninepatch' = 'NinePatch'
        'Particles' = 'Particles'
        'Text' = 'Text'
        'SpriteFont' = 'SpriteFont'
        'tiledsprite' = 'TiledSprite'
        'HTMLElement' = 'HTMLElement'
    }
    
    if ($typeMap.ContainsKey($PluginId)) {
        return $typeMap[$PluginId]
    }
    else {
        return "Unknown ($PluginId)"
    }
}

function Get-GodotNodeType {
    param([string]$PluginId)
    
    $nodeMap = @{
        'Sprite' = 'AnimatedSprite2D'
        'TiledBg' = 'Sprite2D'
        '9patch' = 'NinePatchRect'
        'skwp_ninepatch' = 'NinePatchRect'
        'Particles' = 'CPUParticles2D'
        'Text' = 'Label'
        'SpriteFont' = 'Label'
        'tiledsprite' = 'Sprite2D'
    }
    
    if ($nodeMap.ContainsKey($PluginId)) {
        return $nodeMap[$PluginId]
    }
    else {
        return "Node2D"
    }
}

function Parse-C2Project {
    param([string]$CaprojPath)
    
    Write-Log "`n=== Parsing Construct 2 Project ===" "Cyan"
    Write-Log "Project: $CaprojPath`n" "Gray"
    
    [xml]$project = Get-Content $CaprojPath
    $projectDir = Get-C2ProjectDirectory $CaprojPath
    
    $objects = @()
    $families = @()
    
    # Parse families first
    Write-Log "Parsing families..." "Yellow"
    foreach ($family in $project.SelectNodes('//family')) {
        $familyData = [PSCustomObject]@{
            Name = $family.name
            Members = @()
        }
        
        foreach ($member in $family.SelectNodes('.//family-member')) {
            $familyData.Members += $member.InnerText
        }
        
        $families += $familyData
        Write-Log "  Found family: $($familyData.Name) ($($familyData.Members.Count) members)" "Gray"
    }
    
    # Parse object types
    Write-Log "`nParsing object types..." "Yellow"
    $objectCount = 0
    
    foreach ($objType in $project.SelectNodes('//object-type')) {
        $objectCount++
        
        # Get plugin ID from child <plugin> tag
        $pluginNode = $objType.SelectSingleNode('.//plugin')
        $pluginId = if ($pluginNode) { $pluginNode.GetAttribute('id') } else { 'Unknown' }
        
        $obj = [PSCustomObject]@{
            Name = $objType.name
            PluginId = $pluginId
            C2Type = ''
            GodotNodeType = ''
            InstanceVars = @()
            Behaviors = @()
            Effects = @()
            Animations = @()
            Families = @()
            Properties = @{}
            AssetFiles = @()
        }
        
        $obj.C2Type = Get-C2ObjectType $obj.PluginId
        $obj.GodotNodeType = Get-GodotNodeType $obj.PluginId
        
        # Check family membership
        foreach ($family in $families) {
            if ($family.Members -contains $obj.Name) {
                $obj.Families += $family.Name
            }
        }
        
        # Extract instance variables
        foreach ($instVar in $objType.SelectNodes('.//instance-variable')) {
            $obj.InstanceVars += [PSCustomObject]@{
                Name = $instVar.name
                Type = $instVar.type
                InitialValue = $instVar.'initial-value'
                Comment = $instVar.comment
            }
        }
        
        # Extract behaviors
        foreach ($behavior in $objType.SelectNodes('.//behavior-type')) {
            $behaviorData = [PSCustomObject]@{
                Name = $behavior.name
                Id = $behavior.'behavior-id'
                Properties = @{}
            }
            
            # Get behavior properties
            foreach ($prop in $behavior.SelectNodes('.//property')) {
                $behaviorData.Properties[$prop.name] = $prop.'#text'
            }
            
            $obj.Behaviors += $behaviorData
        }
        
        # Extract effects
        foreach ($effect in $objType.SelectNodes('.//effect')) {
            $obj.Effects += [PSCustomObject]@{
                Name = $effect.name
                Type = $effect.'effect-type'
            }
        }
        
        # Extract animations and frame files (for Sprites)
        if ($obj.PluginId -eq 'Sprite') {
            foreach ($anim in $objType.SelectNodes('.//animation')) {
                $animName = $anim.GetAttribute('name')
                
                $animData = [PSCustomObject]@{
                    Name = $animName
                    Speed = $anim.GetAttribute('speed')
                    Loop = ($anim.GetAttribute('repeatcount') -eq "0")
                    RepeatCount = $anim.GetAttribute('repeatcount')
                    RepeatTo = $anim.GetAttribute('repeatto')
                    PingPong = ($anim.GetAttribute('pingpong') -eq "1")
                    Frames = @()
                }
                
                # Build the expected animation folder path
                $animFolderPath = Join-Path $projectDir "Animations\$($obj.Name)\$animName"
                
                Write-Log "    Looking for animation folder: $animFolderPath" "DarkGray"
                
                if (Test-Path $animFolderPath) {
                    # Get all image files in the animation folder, sorted by name
                    $frameFiles = Get-ChildItem -Path $animFolderPath -Filter "*.png" | Sort-Object Name
                    
                    Write-Log "      Found $($frameFiles.Count) frame files" "DarkGray"
                    
                    # Match frame files with frame definitions from XML
                    $frameIndex = 0
                    foreach ($frame in $anim.SelectNodes('.//frame')) {
                        $duration = $frame.GetAttribute('duration')
                        
                        # Try to get the corresponding file
                        $frameFile = $null
                        if ($frameIndex -lt $frameFiles.Count) {
                            $frameFile = $frameFiles[$frameIndex]
                        }
                        
                        if ($frameFile) {
                            $animData.Frames += [PSCustomObject]@{
                                ImageFile = $frameFile.Name
                                FullPath = $frameFile.FullName
                                Duration = if ($duration) { $duration } else { 1.0 }
                                Exists = $true
                            }
                            
                            $obj.AssetFiles += $frameFile.FullName
                            Write-Log "        Frame $frameIndex`: $($frameFile.Name)" "DarkGray"
                        }
                        else {
                            Write-Log "        Frame $frameIndex`: MISSING" "Yellow"
                        }
                        
                        $frameIndex++
                    }
                }
                else {
                    Write-Log "      Animation folder not found!" "Yellow"
                }
                
                $obj.Animations += $animData
            }
        }
        
        # Extract other properties
        foreach ($prop in $objType.SelectNodes('.//property')) {
            $propName = $prop.name
            $propValue = $prop.'#text'
            if ($propName -and $propValue) {
                $obj.Properties[$propName] = $propValue
            }
        }
        
        # For TiledBackground and 9-Patch, get texture file from Textures folder
        if ($obj.PluginId -eq 'TiledBg' -or $obj.PluginId -like '*ninepatch*') {
            # Look in Textures folder for files matching the object name
            $texturesPath = Join-Path $projectDir "Textures"
            
            if (Test-Path $texturesPath) {
                # Try to find texture file with object name
                $possibleExtensions = @('*.png', '*.jpg', '*.jpeg', '*.gif')
                $foundTexture = $null
                
                foreach ($ext in $possibleExtensions) {
                    $searchPattern = "$($obj.Name)$($ext.Substring(1))"
                    $texturePath = Join-Path $texturesPath $searchPattern
                    
                    if (Test-Path $texturePath) {
                        $foundTexture = $texturePath
                        break
                    }
                }
                
                if ($foundTexture) {
                    $obj.AssetFiles += $foundTexture
                    Write-Log "    Found texture: $(Split-Path $foundTexture -Leaf)" "DarkGray"
                }
                else {
                    Write-Log "    Texture not found in Textures folder for: $($obj.Name)" "Yellow"
                }
            }
            else {
                Write-Log "    Textures folder not found: $texturesPath" "Yellow"
            }
        }
        
        $objects += $obj
        
        Write-Log "  [$objectCount] $($obj.Name) ($($obj.C2Type)) - Plugin: $($obj.PluginId) - Assets: $($obj.AssetFiles.Count)" "Gray"
    }
    
    Write-Log "`nFound $($objects.Count) objects and $($families.Count) families" "Green"
    
    return @{
        Objects = $objects
        Families = $families
    }
}

function Copy-ObjectAssets {
    param(
        [PSCustomObject]$Object,
        [string]$GodotProjectPath
    )
    
    $copiedFiles = @()
    
    # For sprites, we need to track which animation each frame belongs to
    if ($Object.PluginId -eq 'Sprite') {
        foreach ($anim in $Object.Animations) {
            $animIndex = 0
            foreach ($frame in $anim.Frames) {
                if ($frame.Exists -and (Test-Path $frame.FullPath)) {
                    $fileName = Split-Path $frame.FullPath -Leaf
                    $extension = [System.IO.Path]::GetExtension($fileName)
                    
                    # Create a unique filename: objectname_animationname_frameindex.ext
                    $newFileName = "$($Object.Name.ToLower())_$($anim.Name.ToLower())_$($animIndex.ToString('000'))$extension"
                    
                    $destFolder = "assets/sprites/$($Object.Name.ToLower())"
                    $fullDestFolder = Join-Path $GodotProjectPath $destFolder
                    
                    if (-not (Test-Path $fullDestFolder)) {
                        New-Item -ItemType Directory -Path $fullDestFolder -Force | Out-Null
                    }
                    
                    $destPath = Join-Path $fullDestFolder $newFileName
                    
                    try {
                        Copy-Item -Path $frame.FullPath -Destination $destPath -Force
                        $copiedFiles += [PSCustomObject]@{
                            SourcePath = $frame.FullPath
                            DestPath = $destPath
                            RelativePath = "$destFolder/$newFileName"
                            AnimationName = $anim.Name
                            FrameIndex = $animIndex
                        }
                    }
                    catch {
                        Write-Log "Failed to copy $($frame.FullPath) : $_" "Red"
                    }
                }
                $animIndex++
            }
        }
    }
    else {
        # For non-sprites (textures, 9-patch, etc.)
        foreach ($assetPath in $Object.AssetFiles) {
            if (Test-Path $assetPath) {
                $fileName = Split-Path $assetPath -Leaf
                
                $destFolder = 'assets/textures'
                $fullDestFolder = Join-Path $GodotProjectPath $destFolder
                
                if (-not (Test-Path $fullDestFolder)) {
                    New-Item -ItemType Directory -Path $fullDestFolder -Force | Out-Null
                }
                
                $destPath = Join-Path $fullDestFolder $fileName
                
                try {
                    Copy-Item -Path $assetPath -Destination $destPath -Force
                    $copiedFiles += [PSCustomObject]@{
                        SourcePath = $assetPath
                        DestPath = $destPath
                        RelativePath = "$destFolder/$fileName"
                    }
                }
                catch {
                    Write-Log "Failed to copy $assetPath : $_" "Red"
                }
            }
        }
    }
    
    return $copiedFiles
}

function Generate-SpriteFramesResource {
    param(
        [PSCustomObject]$Object,
        [string]$GodotProjectPath,
        [array]$CopiedAssets
    )
    
    if ($Object.Animations.Count -eq 0) {
        return $null
    }
    
    $resourcePath = Join-Path $GodotProjectPath "resources/sprite_frames/$($Object.Name.ToLower())_frames.tres"
    
    # Build external resource references
    $extResources = ""
    $frameIndex = 1
    
    foreach ($anim in $Object.Animations) {
        foreach ($frame in $anim.Frames) {
            $assetInfo = $CopiedAssets | Where-Object { $_.SourcePath -eq $frame.FullPath } | Select-Object -First 1
            if ($assetInfo) {
                $resPath = "res://$($assetInfo.RelativePath -replace '\\', '/')"
                $extResources += "[ext_resource type=`"Texture2D`" path=`"$resPath`" id=`"$frameIndex`"]`n"
                $frameIndex++
            }
        }
    }
    
    # Build animations array
    $animationsArray = "animations = [`n"
    $animCount = 0
    $currentFrameId = 1
    
    foreach ($anim in $Object.Animations) {
        if ($animCount -gt 0) { $animationsArray += ",`n" }
        
        $animationsArray += "{`n"
        $animationsArray += "`"frames`": ["
        
        $frameCount = 0
        foreach ($frame in $anim.Frames) {
            if ($frame.Exists) {
                if ($frameCount -gt 0) { $animationsArray += ", " }
                $animationsArray += "{`n"
                $animationsArray += "`"duration`": $($frame.Duration),`n"
                $animationsArray += "`"texture`": ExtResource(`"$currentFrameId`")`n"
                $animationsArray += "}"
                $frameCount++
                $currentFrameId++
            }
        }
        
        $animationsArray += "],`n"
        $animationsArray += "`"loop`": $($anim.Loop.ToString().ToLower()),`n"
        $animationsArray += "`"name`": `"$($anim.Name)`",`n"
        $animationsArray += "`"speed`": $($anim.Speed)`n"
        $animationsArray += "}"
        
        $animCount++
    }
    
    $animationsArray += "`n]"
    
    $resourceContent = @"
[gd_resource type="SpriteFrames" load_steps=$($frameIndex) format=3]

$extResources
[resource]
$animationsArray
"@
    
    Set-Content -Path $resourcePath -Value $resourceContent
    return $resourcePath
}

function Generate-ObjectScene {
    param(
        [PSCustomObject]$Object,
        [string]$GodotProjectPath,
        [string]$SpriteFramesPath,
        [array]$CopiedAssets
    )
    
    $scenePath = Join-Path $GodotProjectPath "scenes/objects/$($Object.Name.ToLower()).tscn"
    
    $loadSteps = 1
    $extResources = ""
    $sceneContent = ""
    
    # Handle different object types
    switch ($Object.PluginId) {
        'Sprite' {
            if ($SpriteFramesPath) {
                $loadSteps = 2
                $relPath = "res://resources/sprite_frames/$($Object.Name.ToLower())_frames.tres"
                $extResources = "[ext_resource type=`"SpriteFrames`" path=`"$relPath`" id=`"1_frames`"]`n"
                
                $sceneContent = @"
[gd_scene load_steps=$loadSteps format=3 uid="uid://$(New-Guid)"]

$extResources
[node name="$($Object.Name)" type="AnimatedSprite2D"]
sprite_frames = ExtResource("1_frames")
"@
                
                if ($Object.Animations.Count -gt 0) {
                    $sceneContent += "animation = `"$($Object.Animations[0].Name)`"`n"
                }
            }
            else {
                # Fallback if no animations found
                $sceneContent = @"
[gd_scene load_steps=1 format=3 uid="uid://$(New-Guid)"]

[node name="$($Object.Name)" type="AnimatedSprite2D"]
"@
            }
        }
        
        'TiledBg' {
            # Find the texture file
            $textureAsset = $CopiedAssets | Select-Object -First 1
            if ($textureAsset) {
                $loadSteps = 2
                $texturePath = "res://$($textureAsset.RelativePath -replace '\\', '/')"
                $extResources = "[ext_resource type=`"Texture2D`" path=`"$texturePath`" id=`"1_texture`"]`n"
                
                $sceneContent = @"
[gd_scene load_steps=$loadSteps format=3 uid="uid://$(New-Guid)"]

$extResources
[node name="$($Object.Name)" type="TextureRect"]
texture = ExtResource("1_texture")
expand_mode = 1
stretch_mode = 1
"@
            }
            else {
                $sceneContent = @"
[gd_scene load_steps=1 format=3 uid="uid://$(New-Guid)"]

[node name="$($Object.Name)" type="TextureRect"]
"@
            }
        }
        
        default {
            # Handle 9-patch and other texture-based objects
            if ($Object.PluginId -like '*ninepatch*') {
                $textureAsset = $CopiedAssets | Select-Object -First 1
                if ($textureAsset) {
                    $loadSteps = 2
                    $texturePath = "res://$($textureAsset.RelativePath -replace '\\', '/')"
                    $extResources = "[ext_resource type=`"Texture2D`" path=`"$texturePath`" id=`"1_texture`"]`n"
                    
                    # Try to get margin values from properties
                    $leftMargin = if ($Object.Properties['left-margin']) { $Object.Properties['left-margin'] } else { 10 }
                    $rightMargin = if ($Object.Properties['right-margin']) { $Object.Properties['right-margin'] } else { 10 }
                    $topMargin = if ($Object.Properties['top-margin']) { $Object.Properties['top-margin'] } else { 10 }
                    $bottomMargin = if ($Object.Properties['bottom-margin']) { $Object.Properties['bottom-margin'] } else { 10 }
                    
                    $sceneContent = @"
[gd_scene load_steps=$loadSteps format=3 uid="uid://$(New-Guid)"]

$extResources
[node name="$($Object.Name)" type="NinePatchRect"]
texture = ExtResource("1_texture")
patch_margin_left = $leftMargin
patch_margin_top = $topMargin
patch_margin_right = $rightMargin
patch_margin_bottom = $bottomMargin
"@
                }
                else {
                    $sceneContent = @"
[gd_scene load_steps=1 format=3 uid="uid://$(New-Guid)"]

[node name="$($Object.Name)" type="NinePatchRect"]
"@
                }
            }
            elseif ($Object.PluginId -eq 'Text') {
                # Get text properties
                $text = if ($Object.Properties['text']) { $Object.Properties['text'] } else { "Text" }
                $fontSize = if ($Object.Properties['font-size']) { $Object.Properties['font-size'] } else { 16 }
                
                $sceneContent = @"
[gd_scene load_steps=1 format=3 uid="uid://$(New-Guid)"]

[node name="$($Object.Name)" type="Label"]
text = "$text"
"@
            }
            else {
                # Generic Node2D fallback
                $sceneContent = @"
[gd_scene load_steps=1 format=3 uid="uid://$(New-Guid)"]

[node name="$($Object.Name)" type="Node2D"]
"@
            }
        }
    }
    
    Set-Content -Path $scenePath -Value $sceneContent
    return $scenePath
}

function Export-DeferredLogicCSV {
    param(
        [array]$Objects,
        [array]$Families,
        [string]$OutputPath
    )
    
    $csvData = @()
    
    foreach ($obj in $Objects) {
        $row = [PSCustomObject]@{
            'Object Name' = $obj.Name
            'C2 Type' = $obj.C2Type
            'Godot Node Type' = $obj.GodotNodeType
            'Plugin ID' = $obj.PluginId
            'Family Membership' = ($obj.Families -join ', ')
            'Instance Variables' = ($obj.InstanceVars | ForEach-Object { "$($_.Name):$($_.Type)=$($_.InitialValue)" }) -join '; '
            'Behaviors' = ($obj.Behaviors | ForEach-Object { "$($_.Name) ($($_.Id))" }) -join '; '
            'Effects' = ($obj.Effects | ForEach-Object { "$($_.Name) ($($_.Type))" }) -join '; '
            'Animation Count' = $obj.Animations.Count
            'Animation Names' = ($obj.Animations | ForEach-Object { $_.Name }) -join ', '
            'Properties Count' = $obj.Properties.Count
            'Has Collision' = ($obj.Properties['collisions'] -eq 'enabled')
            'Notes' = ''
        }
        
        $csvData += $row
    }
    
    $csvData | Export-Csv -Path $OutputPath -NoTypeInformation -Encoding UTF8
    
    Write-Log "`nExported deferred logic CSV: $OutputPath" "Green"
}

function Export-BehaviorInventory {
    param(
        [array]$Objects,
        [string]$OutputPath
    )
    
    $behaviorMap = @{}
    
    foreach ($obj in $Objects) {
        foreach ($behavior in $obj.Behaviors) {
            $key = "$($behavior.Id)"
            
            if (-not $behaviorMap.ContainsKey($key)) {
                $behaviorMap[$key] = [PSCustomObject]@{
                    'Behavior ID' = $behavior.Id
                    'Common Name' = $behavior.Name
                    'Used By Objects' = @()
                    'Total Usage Count' = 0
                    'Properties' = ($behavior.Properties.Keys -join ', ')
                    'Implementation Status' = 'PENDING'
                    'Godot Equivalent' = ''
                    'Notes' = ''
                }
            }
            
            $behaviorMap[$key].'Used By Objects' += $obj.Name
            $behaviorMap[$key].'Total Usage Count'++
        }
    }
    
    $behaviorInventory = $behaviorMap.Values | ForEach-Object {
        [PSCustomObject]@{
            'Behavior ID' = $_.'Behavior ID'
            'Common Name' = $_.'Common Name'
            'Used By Objects' = ($_.'Used By Objects' -join ', ')
            'Total Usage Count' = $_.'Total Usage Count'
            'Properties' = $_.Properties
            'Implementation Status' = $_.'Implementation Status'
            'Godot Equivalent' = $_.'Godot Equivalent'
            'Notes' = $_.Notes
        }
    } | Sort-Object -Property 'Total Usage Count' -Descending
    
    $behaviorInventory | Export-Csv -Path $OutputPath -NoTypeInformation -Encoding UTF8
    
    Write-Log "Exported behavior inventory: $OutputPath" "Green"
}

#endregion

#region GUI Functions

$script:logTextBox = $null

function Write-Log {
    param(
        [string]$Message,
        [string]$Color = "White"
    )
    
    if ($script:logTextBox) {
        $script:logTextBox.AppendText("$Message`r`n")
        $script:logTextBox.SelectionStart = $script:logTextBox.Text.Length
        $script:logTextBox.ScrollToCaret()
        [System.Windows.Forms.Application]::DoEvents()
    }
    
    # Also write to console for debugging
    Write-Host $Message -ForegroundColor $Color
}

function Start-Conversion {
    param(
        [string]$C2ProjectPath,
        [string]$GodotProjectPath,
        [System.Windows.Forms.Button]$ConvertButton,
        [System.Windows.Forms.ProgressBar]$ProgressBar
    )
    
    try {
        $ConvertButton.Enabled = $false
        $ProgressBar.Value = 0
        
        Write-Log "╔════════════════════════════════════════════════════════════╗" "Cyan"
        Write-Log "║  Construct 2 to Godot Object Converter                    ║" "Cyan"
        Write-Log "║  Phase 1: Visual Assets Only + Logic Documentation        ║" "Cyan"
        Write-Log "╚════════════════════════════════════════════════════════════╝" "Cyan"
        
        $ProgressBar.Value = 10
        
        # Ensure Godot project structure exists
        Ensure-GodotDirectories $GodotProjectPath
        
        $ProgressBar.Value = 20
        
        # Parse C2 project
        $projectData = Parse-C2Project $C2ProjectPath
        
        $ProgressBar.Value = 30
        
        # Process each object
        Write-Log "`n=== Converting Objects ===" "Cyan"
        
        $conversionResults = @()
        $totalObjects = $projectData.Objects.Count
        $currentObject = 0
        
        foreach ($obj in $projectData.Objects) {
            $currentObject++
            $progress = 30 + (($currentObject / $totalObjects) * 50)
            $ProgressBar.Value = [int]$progress
            
            Write-Log "`nProcessing: $($obj.Name)" "Yellow"
            
            # Copy assets
            Write-Log "  Copying assets..." "Gray"
            $copiedAssets = Copy-ObjectAssets -Object $obj -GodotProjectPath $GodotProjectPath
            Write-Log "    Copied $($copiedAssets.Count) files" "Gray"
            
            # Generate SpriteFrames resource (for sprites)
            $spriteFramesPath = $null
            if ($obj.PluginId -eq 'Sprite') {
                Write-Log "  Generating SpriteFrames resource..." "Gray"
                $spriteFramesPath = Generate-SpriteFramesResource -Object $obj -GodotProjectPath $GodotProjectPath -CopiedAssets $copiedAssets
                if ($spriteFramesPath) {
                    Write-Log "    Created: $(Split-Path $spriteFramesPath -Leaf)" "Gray"
                }
            }
            
            # Generate Godot scene
            Write-Log "  Generating Godot scene..." "Gray"
            $scenePath = Generate-ObjectScene -Object $obj -GodotProjectPath $GodotProjectPath -SpriteFramesPath $spriteFramesPath -CopiedAssets $copiedAssets
            Write-Log "    Created: $(Split-Path $scenePath -Leaf)" "Gray"
            
            $conversionResults += [PSCustomObject]@{
                ObjectName = $obj.Name
                Success = $true
                AssetsCopied = $copiedAssets.Count
                ScenePath = $scenePath
            }
            
            Write-Log "  ✓ Complete" "Green"
        }
        
        $ProgressBar.Value = 85
        
        # Export deferred logic documentation
        Write-Log "`n=== Generating Documentation ===" "Cyan"
        
        $csvPath = Join-Path $GodotProjectPath "DEFERRED_LOGIC/object_inventory.csv"
        Export-DeferredLogicCSV -Objects $projectData.Objects -Families $projectData.Families -OutputPath $csvPath
        
        $behaviorCsvPath = Join-Path $GodotProjectPath "DEFERRED_LOGIC/behavior_inventory.csv"
        Export-BehaviorInventory -Objects $projectData.Objects -OutputPath $behaviorCsvPath
        
        $ProgressBar.Value = 100
        
        # Final summary
        Write-Log "`n╔════════════════════════════════════════════════════════════╗" "Green"
        Write-Log "║  Conversion Complete!                                      ║" "Green"
        Write-Log "╚════════════════════════════════════════════════════════════╝" "Green"
        
        Write-Log "`nSummary:" "Cyan"
        Write-Log "  Objects converted: $($conversionResults.Count)" "White"
        Write-Log "  Total assets copied: $(($conversionResults | Measure-Object -Property AssetsCopied -Sum).Sum)" "White"
        Write-Log "  Scenes created: $(Join-Path $GodotProjectPath 'scenes/objects')" "White"
        Write-Log "  Documentation: $(Join-Path $GodotProjectPath 'DEFERRED_LOGIC')" "White"
        
        Write-Log "`nNext Steps:" "Yellow"
        Write-Log "  1. Open Godot project and verify scenes load correctly" "Gray"
        Write-Log "  2. Review DEFERRED_LOGIC/object_inventory.csv for implementation planning" "Gray"
        Write-Log "  3. Review DEFERRED_LOGIC/behavior_inventory.csv to prioritize behavior conversion" "Gray"
        Write-Log "  4. Test asset quality and animation playback" "Gray"
        
        [System.Windows.Forms.MessageBox]::Show("Conversion completed successfully!`n`nObjects converted: $($conversionResults.Count)", "Success", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Information)
    }
    catch {
        Write-Log "`n!!! ERROR !!!" "Red"
        Write-Log $_.Exception.Message "Red"
        Write-Log $_.ScriptStackTrace "Red"
        [System.Windows.Forms.MessageBox]::Show("Conversion failed: $($_.Exception.Message)", "Error", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Error)
    }
    finally {
        $ConvertButton.Enabled = $true
    }
}

#endregion

#region Create GUI

# Create main form
$form = New-Object System.Windows.Forms.Form
$form.Text = "C2 to Godot Converter"
$form.Size = New-Object System.Drawing.Size(800, 600)
$form.StartPosition = "CenterScreen"
$form.FormBorderStyle = "FixedDialog"
$form.MaximizeBox = $false

# Title Label
$titleLabel = New-Object System.Windows.Forms.Label
$titleLabel.Location = New-Object System.Drawing.Point(10, 10)
$titleLabel.Size = New-Object System.Drawing.Size(760, 30)
$titleLabel.Text = "Construct 2 to Godot Object Converter"
$titleLabel.Font = New-Object System.Drawing.Font("Segoe UI", 14, [System.Drawing.FontStyle]::Bold)
$titleLabel.TextAlign = "MiddleCenter"
$form.Controls.Add($titleLabel)

# Subtitle Label
$subtitleLabel = New-Object System.Windows.Forms.Label
$subtitleLabel.Location = New-Object System.Drawing.Point(10, 45)
$subtitleLabel.Size = New-Object System.Drawing.Size(760, 20)
$subtitleLabel.Text = "Phase 1: Visual Assets Only + Logic Documentation"
$subtitleLabel.Font = New-Object System.Drawing.Font("Segoe UI", 9)
$subtitleLabel.TextAlign = "MiddleCenter"
$subtitleLabel.ForeColor = [System.Drawing.Color]::Gray
$form.Controls.Add($subtitleLabel)

# Source Project Group
$sourceGroup = New-Object System.Windows.Forms.GroupBox
$sourceGroup.Location = New-Object System.Drawing.Point(10, 75)
$sourceGroup.Size = New-Object System.Drawing.Size(760, 70)
$sourceGroup.Text = "Construct 2 Project"
$form.Controls.Add($sourceGroup)

$sourceLabel = New-Object System.Windows.Forms.Label
$sourceLabel.Location = New-Object System.Drawing.Point(10, 25)
$sourceLabel.Size = New-Object System.Drawing.Size(100, 20)
$sourceLabel.Text = "Project File (.caproj):"
$sourceGroup.Controls.Add($sourceLabel)

$sourceTextBox = New-Object System.Windows.Forms.TextBox
$sourceTextBox.Location = New-Object System.Drawing.Point(10, 45)
$sourceTextBox.Size = New-Object System.Drawing.Size(640, 20)
$sourceTextBox.ReadOnly = $true
$sourceGroup.Controls.Add($sourceTextBox)

$sourceBrowseButton = New-Object System.Windows.Forms.Button
$sourceBrowseButton.Location = New-Object System.Drawing.Point(660, 43)
$sourceBrowseButton.Size = New-Object System.Drawing.Size(85, 23)
$sourceBrowseButton.Text = "Browse..."
$sourceBrowseButton.Add_Click({
    $openFileDialog = New-Object System.Windows.Forms.OpenFileDialog
    $openFileDialog.Filter = "Construct 2 Project (*.caproj)|*.caproj"
    $openFileDialog.Title = "Select Construct 2 Project File"
    
    if ($openFileDialog.ShowDialog() -eq "OK") {
        $sourceTextBox.Text = $openFileDialog.FileName
    }
})
$sourceGroup.Controls.Add($sourceBrowseButton)

# Destination Project Group
$destGroup = New-Object System.Windows.Forms.GroupBox
$destGroup.Location = New-Object System.Drawing.Point(10, 155)
$destGroup.Size = New-Object System.Drawing.Size(760, 70)
$destGroup.Text = "Godot Project"
$form.Controls.Add($destGroup)

$destLabel = New-Object System.Windows.Forms.Label
$destLabel.Location = New-Object System.Drawing.Point(10, 25)
$destLabel.Size = New-Object System.Drawing.Size(120, 20)
$destLabel.Text = "Project Folder:"
$destGroup.Controls.Add($destLabel)

$destTextBox = New-Object System.Windows.Forms.TextBox
$destTextBox.Location = New-Object System.Drawing.Point(10, 45)
$destTextBox.Size = New-Object System.Drawing.Size(640, 20)
$destTextBox.ReadOnly = $true
$destGroup.Controls.Add($destTextBox)

$destBrowseButton = New-Object System.Windows.Forms.Button
$destBrowseButton.Location = New-Object System.Drawing.Point(660, 43)
$destBrowseButton.Size = New-Object System.Drawing.Size(85, 23)
$destBrowseButton.Text = "Browse..."
$destBrowseButton.Add_Click({
    $folderBrowserDialog = New-Object System.Windows.Forms.FolderBrowserDialog
    $folderBrowserDialog.Description = "Select Godot Project Folder"
    
    if ($folderBrowserDialog.ShowDialog() -eq "OK") {
        $destTextBox.Text = $folderBrowserDialog.SelectedPath
    }
})
$destGroup.Controls.Add($destBrowseButton)

# Progress Bar
$progressBar = New-Object System.Windows.Forms.ProgressBar
$progressBar.Location = New-Object System.Drawing.Point(10, 235)
$progressBar.Size = New-Object System.Drawing.Size(760, 23)
$progressBar.Minimum = 0
$progressBar.Maximum = 100
$progressBar.Value = 0
$form.Controls.Add($progressBar)

# Convert Button
$convertButton = New-Object System.Windows.Forms.Button
$convertButton.Location = New-Object System.Drawing.Point(345, 268)
$convertButton.Size = New-Object System.Drawing.Size(100, 30)
$convertButton.Text = "Convert"
$convertButton.Font = New-Object System.Drawing.Font("Segoe UI", 10, [System.Drawing.FontStyle]::Bold)
$convertButton.Add_Click({
    if ([string]::IsNullOrWhiteSpace($sourceTextBox.Text)) {
        [System.Windows.Forms.MessageBox]::Show("Please select a Construct 2 project file.", "Missing Input", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Warning)
        return
    }
    
    if ([string]::IsNullOrWhiteSpace($destTextBox.Text)) {
        [System.Windows.Forms.MessageBox]::Show("Please select a Godot project folder.", "Missing Input", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Warning)
        return
    }
    
    if (-not (Test-Path $sourceTextBox.Text)) {
        [System.Windows.Forms.MessageBox]::Show("The selected Construct 2 project file does not exist.", "Invalid Path", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Error)
        return
    }
    
    if (-not (Test-Path $destTextBox.Text)) {
        $result = [System.Windows.Forms.MessageBox]::Show("The selected Godot project folder does not exist. Create it?", "Create Folder", [System.Windows.Forms.MessageBoxButtons]::YesNo, [System.Windows.Forms.MessageBoxIcon]::Question)
        if ($result -eq "Yes") {
            New-Item -ItemType Directory -Path $destTextBox.Text -Force | Out-Null
        }
        else {
            return
        }
    }
    
    # Clear log
    $script:logTextBox.Clear()
    
    # Start conversion
    Start-Conversion -C2ProjectPath $sourceTextBox.Text -GodotProjectPath $destTextBox.Text -ConvertButton $convertButton -ProgressBar $progressBar
})
$form.Controls.Add($convertButton)

# Console Output Group
$consoleGroup = New-Object System.Windows.Forms.GroupBox
$consoleGroup.Location = New-Object System.Drawing.Point(10, 308)
$consoleGroup.Size = New-Object System.Drawing.Size(760, 240)
$consoleGroup.Text = "Console Output"
$form.Controls.Add($consoleGroup)

# Log TextBox
$script:logTextBox = New-Object System.Windows.Forms.TextBox
$script:logTextBox.Location = New-Object System.Drawing.Point(10, 20)
$script:logTextBox.Size = New-Object System.Drawing.Size(740, 210)
$script:logTextBox.Multiline = $true
$script:logTextBox.ScrollBars = "Vertical"
$script:logTextBox.ReadOnly = $true
$script:logTextBox.Font = New-Object System.Drawing.Font("Consolas", 9)
$script:logTextBox.BackColor = [System.Drawing.Color]::Black
$script:logTextBox.ForeColor = [System.Drawing.Color]::LightGreen
$consoleGroup.Controls.Add($script:logTextBox)

# Initial log message
Write-Log "Ready to convert. Please select your Construct 2 project and Godot destination folder." "Cyan"

#endregion

# Show form
[void]$form.ShowDialog()