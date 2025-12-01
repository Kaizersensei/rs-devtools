export const COLORS = {
    body: 'rgba(0, 255, 0, 0.3)',
    bodyBorder: '#00ff00',
    attack: 'rgba(255, 0, 0, 0.3)',
    attackBorder: '#ff0000',
    offset: '#00ffff',
    grid: '#333'
};

export const DEFAULT_FRAME_DURATION = 0.1; // 100ms standard
export const ZOOM_LEVELS = [0.5, 1, 2, 3, 4, 6, 8];

export const GODOT_TEMPLATE_HEADER = `[gd_scene load_steps=10 format=3 uid="uid://densetsu_generated"]

[node name="Character" type="CharacterBody2D"]
`;
