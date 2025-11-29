export interface Point {
  x: number;
  y: number;
}

export interface Dimensions {
  width: number;
  height: number;
}

// --- Sprite Types ---

export interface SpriteFrame {
  id: string;
  x: number;
  y: number;
  width: number;
  height: number;
  duration: number; // in seconds
  hotspot: Point;
  actionPoint: Point;
  hitbox: { x: number; y: number; width: number; height: number };
}

export interface SpriteAnimation {
  id: string;
  name: string;
  frames: SpriteFrame[];
  imagePath: string; // The filename of the spritesheet
  loop: boolean;
}

export interface SpriteData {
  name: string;
  animations: SpriteAnimation[];
}

// --- Brickset Types ---

export enum BrickType {
  EMPTY = 'empty',
  SOLID = 'solid',
  TOP_SOLID = 'top_solid', // Platform
  SLOPE_NW = 'slope_nw',
  SLOPE_NE = 'slope_ne',
  SLOPE_SW = 'slope_sw',
  SLOPE_SE = 'slope_se',
}

export enum BrickMechanic {
  NONE = 'none',
  ICE = 'ice',
  WATER = 'water',
  HURT = 'hurt',
  TREADMILL_LEFT = 'treadmill_left',
  TREADMILL_RIGHT = 'treadmill_right',
  CLIMBABLE = 'climbable'
}

export interface Brick {
  id: number;
  type: BrickType;
  mechanic?: BrickMechanic;
  priority?: boolean; // true = foreground
  animationDelay?: number;
  nextBrickId?: number;
}

export interface BricksetData {
  name: string;
  imagePath: string;
  tileWidth: number;
  tileHeight: number;
  bricks: Record<number, Brick>; // Keyed by grid index
}

// --- Background Types ---

export interface BgLayer {
  id: string;
  imagePath: string;
  parallaxX: number;
  parallaxY: number;
  autoScrollX: number;
  autoScrollY: number;
  repeatX: boolean;
  repeatY: boolean;
  yOffset: number;
  zIndex: number;
}

export interface BackgroundData {
  name: string;
  layers: BgLayer[];
}