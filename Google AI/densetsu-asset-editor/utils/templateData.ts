
import { ProjectData, UploadedImage } from '../types';

// Solid 64x128 colored rectangles (Base64 PNGs) for visibility
// Blue for Neutral/Idle
const IMG_BLUE = "data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAEAAAACACAIAAAyCgIArAAAABGdBTUEAALGPC/xhBQAAAAlwSFlzAAAOxAAADsQBlSsOGwAAABhJREFUeF7twYEAAAAAw6D7U19hUJ0AAHgDQAABm0Xg2AAAAABJRU5ErkJggg==";
// Green for Move
const IMG_GREEN = "data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAEAAAACACAIAAAyCgIArAAAABGdBTUEAALGPC/xhBQAAAAlwSFlzAAAOxAAADsQBlSsOGwAAABhJREFUeF7twQEAAAAAw6D5U1/hAFUAAHgDAUAAAZq928kAAAAASUVORK5CYII=";
// Red for Attack
const IMG_RED = "data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAEAAAACACAIAAAyCgIArAAAABGdBTUEAALGPC/xhBQAAAAlwSFlzAAAOxAAADsQBlSsOGwAAABhJREFUeF7twQ0BAAAAwqD7U1/gCVUAAHgDAxAAAfF05O0AAAAASUVORK5CYII=";
// Yellow for Pain/Fall
const IMG_YELLOW = "data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAEAAAACACAIAAAyCgIArAAAABGdBTUEAALGPC/xhBQAAAAlwSFlzAAAOxAAADsQBlSsOGwAAABhJREFUeF7twTEBAAAAwqD1T20MHyAAHgAAAQABVH31UQAAAABJRU5ErkJggg==";

const IMG_ID_IDLE = 'img_idle_base';
const IMG_ID_WALK = 'img_walk_base';
const IMG_ID_ATTACK = 'img_attack_base';
const IMG_ID_PAIN = 'img_pain_base';

const images: Record<string, UploadedImage> = {
  [IMG_ID_IDLE]: {
    id: IMG_ID_IDLE,
    name: 'placeholder_idle.png',
    url: IMG_BLUE,
    width: 64,
    height: 128
  },
  [IMG_ID_WALK]: {
    id: IMG_ID_WALK,
    name: 'placeholder_walk.png',
    url: IMG_GREEN,
    width: 64,
    height: 128
  },
  [IMG_ID_ATTACK]: {
    id: IMG_ID_ATTACK,
    name: 'placeholder_attack.png',
    url: IMG_RED,
    width: 64,
    height: 128
  },
  [IMG_ID_PAIN]: {
    id: IMG_ID_PAIN,
    name: 'placeholder_pain.png',
    url: IMG_YELLOW,
    width: 64,
    height: 128
  }
};

const DEFAULT_OFFSET = { x: 32, y: 128 }; // Bottom center of 64x128 sprite
const DEFAULT_BODY = { id: "b_def", type: "body" as const, x: 16, y: 20, w: 32, h: 108 };

export const OPENBOR_TEMPLATE: ProjectData = {
  name: "Kula_Template",
  images: images,
  animations: [
    {
      id: "anim_idle",
      name: "IDLE",
      isLooping: true,
      frames: [
        {
          id: "fr_idle_1",
          imageId: IMG_ID_IDLE,
          duration: 2.0,
          offset: DEFAULT_OFFSET,
          boxes: [{ ...DEFAULT_BODY, id: "b_idle_1" }]
        }
      ]
    },
    {
      id: "anim_walk",
      name: "WALK",
      isLooping: true,
      frames: [
        {
          id: "fr_walk_1",
          imageId: IMG_ID_WALK,
          duration: 0.15,
          offset: DEFAULT_OFFSET,
          boxes: [{ ...DEFAULT_BODY, id: "b_walk_1" }]
        },
        {
          id: "fr_walk_2",
          imageId: IMG_ID_IDLE,
          duration: 0.15,
          offset: DEFAULT_OFFSET,
          boxes: [{ ...DEFAULT_BODY, id: "b_walk_2" }]
        }
      ]
    },
    {
        id: "anim_run",
        name: "RUN",
        isLooping: true,
        frames: [
          {
            id: "fr_run_1",
            imageId: IMG_ID_WALK,
            duration: 0.1,
            offset: DEFAULT_OFFSET,
            boxes: [{ ...DEFAULT_BODY, id: "b_run_1" }]
          }
        ]
    },
    {
      id: "anim_attack1",
      name: "ATTACK1",
      isLooping: false,
      frames: [
        {
          id: "fr_atk1_1",
          imageId: IMG_ID_IDLE, // Windup
          duration: 0.08,
          offset: DEFAULT_OFFSET,
          boxes: [{ ...DEFAULT_BODY, id: "b_atk1_1" }]
        },
        {
          id: "fr_atk1_2",
          imageId: IMG_ID_ATTACK, // Hit
          duration: 0.12,
          offset: DEFAULT_OFFSET,
          boxes: [
            { ...DEFAULT_BODY, id: "b_atk1_2" },
            { id: "h_atk1_2", type: "attack", x: 40, y: 30, w: 50, h: 20 }
          ]
        },
        {
          id: "fr_atk1_3",
          imageId: IMG_ID_IDLE, // Recovery
          duration: 0.1,
          offset: DEFAULT_OFFSET,
          boxes: [{ ...DEFAULT_BODY, id: "b_atk1_3" }]
        }
      ]
    },
    {
        id: "anim_attack2",
        name: "ATTACK2",
        isLooping: false,
        frames: [
            { id: "fr_atk2_1", imageId: IMG_ID_IDLE, duration: 0.08, offset: DEFAULT_OFFSET, boxes: [{...DEFAULT_BODY, id: "b_atk2_1"}] },
            { id: "fr_atk2_2", imageId: IMG_ID_ATTACK, duration: 0.12, offset: DEFAULT_OFFSET, boxes: [{...DEFAULT_BODY, id: "b_atk2_2"}, {id: "h_atk2_2", type:"attack", x:35, y:50, w:55, h:20}] },
            { id: "fr_atk2_3", imageId: IMG_ID_IDLE, duration: 0.1, offset: DEFAULT_OFFSET, boxes: [{...DEFAULT_BODY, id: "b_atk2_3"}] }
        ]
    },
    {
        id: "anim_attack3",
        name: "ATTACK3",
        isLooping: false,
        frames: [
            { id: "fr_atk3_1", imageId: IMG_ID_IDLE, duration: 0.1, offset: DEFAULT_OFFSET, boxes: [{...DEFAULT_BODY, id: "b_atk3_1"}] },
            { id: "fr_atk3_2", imageId: IMG_ID_ATTACK, duration: 0.15, offset: DEFAULT_OFFSET, boxes: [{...DEFAULT_BODY, id: "b_atk3_2"}, {id: "h_atk3_2", type:"attack", x:30, y:40, w:60, h:40}] },
            { id: "fr_atk3_3", imageId: IMG_ID_IDLE, duration: 0.2, offset: DEFAULT_OFFSET, boxes: [{...DEFAULT_BODY, id: "b_atk3_3"}] }
        ]
    },
    {
        id: "anim_jump",
        name: "JUMP",
        isLooping: false,
        frames: [
            { id: "fr_jump_1", imageId: IMG_ID_WALK, duration: 0.1, offset: DEFAULT_OFFSET, boxes: [{...DEFAULT_BODY, id: "b_jump_1", h: 80, y: 20}] }
        ]
    },
    {
        id: "anim_jumpattack",
        name: "JUMPATTACK",
        isLooping: false,
        frames: [
            { id: "fr_jatk_1", imageId: IMG_ID_ATTACK, duration: 0.3, offset: DEFAULT_OFFSET, boxes: [{...DEFAULT_BODY, id: "b_jatk_1", h: 70, y: 20}, {id: "h_jatk_1", type:"attack", x:30, y:80, w:50, h:30}] }
        ]
    },
    {
      id: "anim_pain",
      name: "PAIN",
      isLooping: false,
      frames: [
        {
          id: "fr_pain_1",
          imageId: IMG_ID_PAIN,
          duration: 0.3,
          offset: DEFAULT_OFFSET,
          boxes: [{ ...DEFAULT_BODY, id: "b_pain_1" }]
        }
      ]
    },
    {
        id: "anim_fall",
        name: "FALL",
        isLooping: false,
        frames: [
            {
                id: "fr_fall_1",
                imageId: IMG_ID_PAIN,
                duration: 0.5,
                offset: DEFAULT_OFFSET,
                boxes: [{ ...DEFAULT_BODY, id: "b_fall_1", x: 10, w: 44, h: 50, y: 70 }] 
            }
        ]
    },
    {
        id: "anim_rise",
        name: "RISE",
        isLooping: false,
        frames: [
            { id: "fr_rise_1", imageId: IMG_ID_IDLE, duration: 0.2, offset: DEFAULT_OFFSET, boxes: [{...DEFAULT_BODY, id: "b_rise_1"}] }
        ]
    },
    {
        id: "anim_block",
        name: "BLOCK",
        isLooping: false,
        frames: [
            { id: "fr_block_1", imageId: IMG_ID_IDLE, duration: 0.2, offset: DEFAULT_OFFSET, boxes: [{...DEFAULT_BODY, id: "b_block_1"}] }
        ]
    },
    {
        id: "anim_grab",
        name: "GRAB",
        isLooping: false,
        frames: [
            { id: "fr_grab_1", imageId: IMG_ID_ATTACK, duration: 0.1, offset: DEFAULT_OFFSET, boxes: [{...DEFAULT_BODY, id: "b_grab_1"}, {id: "h_grab_1", type:"attack", x:35, y:40, w:30, h:20}] }
        ]
    },
    {
        id: "anim_special",
        name: "SPECIAL",
        isLooping: false,
        frames: [
            { id: "fr_spec_1", imageId: IMG_ID_ATTACK, duration: 0.5, offset: DEFAULT_OFFSET, boxes: [{...DEFAULT_BODY, id: "b_spec_1"}, {id: "h_spec_1", type:"attack", x:20, y:20, w:80, h:80}] }
        ]
    }
  ]
};
