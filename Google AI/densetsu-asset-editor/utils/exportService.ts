import { ProjectData } from '../types';

export const generateGodotTSCN = (project: ProjectData): string => {
  let output = `[gd_scene load_steps=${project.animations.length + 5} format=3 uid="uid://densetsu_${Date.now()}"]\n\n`;

  // 1. Define Node Structure
  output += `[node name="${project.name || "Character"}" type="CharacterBody2D"]\n`;
  output += `\n[node name="Sprite2D" type="Sprite2D" parent="."]\n`;
  output += `\n[node name="AnimationPlayer" type="AnimationPlayer" parent="."]\n`;
  output += `libraries = {\n"": SubResource("AnimationLibrary_densetsu")\n}\n`;

  // 2. Define Animation Library
  output += `\n[sub_resource type="AnimationLibrary" id="AnimationLibrary_densetsu"]\n`;
  output += `_data = {\n`;
  project.animations.forEach((anim) => {
    output += `"${anim.name}": SubResource("Animation_${anim.id}"),\n`;
  });
  output += `}\n`;

  // 3. Define Individual Animations
  project.animations.forEach((anim) => {
    // Calculate total length
    const totalLength = anim.frames.reduce((acc, f) => acc + f.duration, 0);
    
    output += `\n[sub_resource type="Animation" id="Animation_${anim.id}"]\n`;
    output += `resource_name = "${anim.name}"\n`;
    output += `length = ${totalLength.toFixed(4)}\n`;
    output += `loop_mode = ${anim.isLooping ? 1 : 0}\n`; // 1 is Linear loop in Godot 4
    
    // Track 0: Texture (Sprite Image)
    output += `tracks/0/type = "value"\n`;
    output += `tracks/0/imported = false\n`;
    output += `tracks/0/enabled = true\n`;
    output += `tracks/0/path = NodePath("Sprite2D:texture")\n`;
    output += `tracks/0/interp = 1\n`;
    output += `tracks/0/loop_wrap = true\n`;
    output += `tracks/0/keys = {\n`;
    output += `"times": PackedFloat32Array(${anim.frames.map((_, i) => {
        let t = 0;
        for(let j=0; j<i; j++) t+=anim.frames[j].duration;
        return t.toFixed(4);
    }).join(", ")}),\n`;
    output += `"transitions": PackedFloat32Array(${anim.frames.map(() => "1").join(", ")}),\n`;
    output += `"update": 1,\n`; // Discrete update
    output += `"values": [${anim.frames.map(f => {
      // NOTE: In a real app, we can't export the image binary into the TSCN easily without making it a .res.
      // We will place a placeholder path. The user must ensure files exist in Godot at "res://sprites/..."
      const imgName = project.images[f.imageId]?.name || "missing.png";
      return `load("res://sprites/${imgName}")`; 
    }).join(", ")}]\n`;
    output += `}\n`;

    // Track 1: Offset (Pivot point)
    output += `tracks/1/type = "value"\n`;
    output += `tracks/1/imported = false\n`;
    output += `tracks/1/enabled = true\n`;
    output += `tracks/1/path = NodePath("Sprite2D:offset")\n`;
    output += `tracks/1/interp = 1\n`;
    output += `tracks/1/loop_wrap = true\n`;
    output += `tracks/1/keys = {\n`;
    output += `"times": PackedFloat32Array(${anim.frames.map((_, i) => {
        let t = 0;
        for(let j=0; j<i; j++) t+=anim.frames[j].duration;
        return t.toFixed(4);
    }).join(", ")}),\n`;
    output += `"transitions": PackedFloat32Array(${anim.frames.map(() => "1").join(", ")}),\n`;
    output += `"update": 1,\n`;
    output += `"values": [${anim.frames.map(f => `Vector2(${f.offset.x}, ${f.offset.y})`).join(", ")}]\n`;
    output += `}\n`;

    // Metadata Track (For Densetsu Engine to parse Boxes)
    // Godot doesn't have a native "Box" track without complex Area2D setups.
    // We will export a method call track that passes box data to a script, or simple metadata.
    // For this editor, we'll assume the Densetsu engine reads a specialized method call "frame_update".
    
    /* 
       Note for Implementation: The request asks for standards. 
       We will simulate a Method Call track "on_frame_data" passing collision data.
    */
    output += `tracks/2/type = "method"\n`;
    output += `tracks/2/imported = false\n`;
    output += `tracks/2/enabled = true\n`;
    output += `tracks/2/path = NodePath(".")\n`;
    output += `tracks/2/interp = 1\n`;
    output += `tracks/2/loop_wrap = true\n`;
    output += `tracks/2/keys = {\n`;
    output += `"times": PackedFloat32Array(${anim.frames.map((_, i) => {
        let t = 0;
        for(let j=0; j<i; j++) t+=anim.frames[j].duration;
        return t.toFixed(4);
    }).join(", ")}),\n`;
    output += `"transitions": PackedFloat32Array(${anim.frames.map(() => "1").join(", ")}),\n`;
    output += `"values": [${anim.frames.map(f => {
        const bodyBoxes = f.boxes.filter(b => b.type === 'body').map(b => `Rect2(${b.x}, ${b.y}, ${b.w}, ${b.h})`);
        const attackBoxes = f.boxes.filter(b => b.type === 'attack').map(b => `Rect2(${b.x}, ${b.y}, ${b.w}, ${b.h})`);
        // Constructing a dictionary for the method call
        return `{ "args": [{ "body": [${bodyBoxes.join(",")}], "attack": [${attackBoxes.join(",")}] }], "method": "apply_frame_data" }`;
    }).join(", ")}]\n`;
    output += `}\n`;
  });

  return output;
};

export const downloadFile = (filename: string, content: string) => {
  const element = document.createElement('a');
  element.setAttribute('href', 'data:text/plain;charset=utf-8,' + encodeURIComponent(content));
  element.setAttribute('download', filename);
  element.style.display = 'none';
  document.body.appendChild(element);
  element.click();
  document.body.removeChild(element);
};
