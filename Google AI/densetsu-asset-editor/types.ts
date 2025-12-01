export type BoxType = 'body' | 'attack';

export interface Rect {
  x: number;
  y: number;
  w: number;
  h: number;
}

export interface CollisionBox extends Rect {
  id: string;
  type: BoxType;
}

export interface Frame {
  id: string;
  imageId: string; // Reference to the uploaded image blob/url
  duration: number; // in seconds (Godot uses seconds)
  offset: { x: number; y: number }; // Pivot point
  boxes: CollisionBox[];
}

export interface Animation {
  id: string;
  name: string;
  isLooping: boolean;
  frames: Frame[];
}

export interface UploadedImage {
  id: string;
  url: string;
  name: string;
  width: number;
  height: number;
}

export interface ProjectData {
  name: string;
  animations: Animation[];
  images: Record<string, UploadedImage>;
}

export type EditorTool = 'select' | 'move_offset' | 'draw_body' | 'draw_attack';
