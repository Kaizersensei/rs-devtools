import { SpriteData, BricksetData, BackgroundData, BrickType, BrickMechanic } from '../types';

export const generateSpriteScript = (data: SpriteData): string => {
  let script = `sprite "${data.name}"\n{\n`;

  data.animations.forEach(anim => {
    script += `    animation "${anim.name}"\n    {\n`;
    script += `        image "${anim.imagePath}"\n`;
    script += `        loop ${anim.loop ? 'true' : 'false'}\n\n`;

    anim.frames.forEach(frame => {
      // frame x y width height hotspot_x hotspot_y duration
      script += `        frame ${frame.x} ${frame.y} ${frame.width} ${frame.height} ${frame.hotspot.x} ${frame.hotspot.y} ${frame.duration}\n`;
      // action point and hitbox are often defined separately or per frame in advanced usage, 
      // but strictly adhering to basics:
      if (frame.hitbox.width > 0) {
          script += `        hitbox ${frame.hitbox.x} ${frame.hitbox.y} ${frame.hitbox.width} ${frame.hitbox.height}\n`;
      }
      script += `        action_point ${frame.actionPoint.x} ${frame.actionPoint.y}\n`;
    });

    script += `    }\n`;
  });

  script += `}\n`;
  return script;
};

export const generateBricksetScript = (data: BricksetData): string => {
  let script = `brickset "${data.name}"\n{\n`;
  script += `    image "${data.imagePath}"\n`;
  script += `    tile_width ${data.tileWidth}\n`;
  script += `    tile_height ${data.tileHeight}\n\n`;

  // Sort brick IDs numerically
  const brickIds = Object.keys(data.bricks).map(Number).sort((a, b) => a - b);

  brickIds.forEach(id => {
    const brick = data.bricks[id];
    // Only generate block if there is something significant about the brick
    const hasType = brick.type !== BrickType.EMPTY;
    const hasMechanic = brick.mechanic && brick.mechanic !== BrickMechanic.NONE;
    const hasAnim = brick.nextBrickId !== undefined && brick.animationDelay !== undefined;
    const hasPriority = brick.priority === true;

    if (hasType || hasMechanic || hasAnim || hasPriority) {
      script += `    brick ${id}\n    {\n`;
      
      if (hasType) {
        script += `        type "${brick.type}"\n`;
      }
      
      if (hasMechanic) {
        script += `        mechanic "${brick.mechanic}"\n`;
      }

      if (hasPriority) {
        script += `        priority "foreground"\n`;
      }

      if (hasAnim) {
        script += `        animation_delay ${brick.animationDelay}\n`;
        script += `        next_brick ${brick.nextBrickId}\n`;
      }

      script += `    }\n`;
    }
  });

  script += `}\n`;
  return script;
};

export const generateBackgroundScript = (data: BackgroundData): string => {
  let script = `background "${data.name}"\n{\n`;
  
  // Sort by zIndex usually, but painter's algorithm implies order in file matters (first is back)
  const sortedLayers = [...data.layers].sort((a, b) => a.zIndex - b.zIndex);

  sortedLayers.forEach(layer => {
    script += `    layer\n    {\n`;
    script += `        image "${layer.imagePath}"\n`;
    script += `        parallax ${layer.parallaxX} ${layer.parallaxY}\n`;
    if (layer.autoScrollX !== 0 || layer.autoScrollY !== 0) {
        script += `        speed ${layer.autoScrollX} ${layer.autoScrollY}\n`;
    }
    script += `        repeat_x ${layer.repeatX ? 'true' : 'false'}\n`;
    script += `        repeat_y ${layer.repeatY ? 'true' : 'false'}\n`;
    script += `        offset 0 ${layer.yOffset}\n`; // Simplified offset
    script += `    }\n`;
  });

  script += `}\n`;
  return script;
};