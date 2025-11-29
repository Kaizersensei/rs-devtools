import React, { useState, useRef, useEffect } from 'react';
import { SpriteData, SpriteAnimation, SpriteFrame } from '../types';
import { generateSpriteScript } from '../utils/scriptGenerators';
import { Input } from './shared/Input';
import { Plus, Trash2, Play, Pause, Save, Image as ImageIcon } from 'lucide-react';

export const SpriteEditor: React.FC = () => {
  const [data, setData] = useState<SpriteData>({
    name: 'NewSprite',
    animations: []
  });
  const [activeAnimId, setActiveAnimId] = useState<string | null>(null);
  const [imageUrl, setImageUrl] = useState<string | null>(null);
  const [imageSize, setImageSize] = useState({ width: 0, height: 0 });
  const [previewFrame, setPreviewFrame] = useState(0);
  const [isPlaying, setIsPlaying] = useState(false);
  const canvasRef = useRef<HTMLCanvasElement>(null);
  const previewCanvasRef = useRef<HTMLCanvasElement>(null);
  
  // Helpers
  const activeAnimation = data.animations.find(a => a.id === activeAnimId);

  const handleImageUpload = (e: React.ChangeEvent<HTMLInputElement>) => {
    const file = e.target.files?.[0];
    if (file) {
      const url = URL.createObjectURL(file);
      const img = new Image();
      img.onload = () => {
        setImageSize({ width: img.width, height: img.height });
        setImageUrl(url);
      };
      img.src = url;
      
      // Update animation image path if active
      if (activeAnimation) {
         updateAnimation(activeAnimation.id, { imagePath: file.name });
      }
    }
  };

  const addAnimation = () => {
    const newAnim: SpriteAnimation = {
      id: crypto.randomUUID(),
      name: `anim_${data.animations.length + 1}`,
      frames: [],
      imagePath: 'sprite.png',
      loop: true
    };
    setData(prev => ({ ...prev, animations: [...prev.animations, newAnim] }));
    setActiveAnimId(newAnim.id);
  };

  const updateAnimation = (id: string, updates: Partial<SpriteAnimation>) => {
    setData(prev => ({
      ...prev,
      animations: prev.animations.map(a => a.id === id ? { ...a, ...updates } : a)
    }));
  };

  const addFrame = () => {
    if (!activeAnimation) return;
    const lastFrame = activeAnimation.frames[activeAnimation.frames.length - 1];
    const newFrame: SpriteFrame = {
      id: crypto.randomUUID(),
      x: lastFrame ? lastFrame.x + lastFrame.width : 0,
      y: lastFrame ? lastFrame.y : 0,
      width: lastFrame ? lastFrame.width : 32,
      height: lastFrame ? lastFrame.height : 32,
      duration: 0.1,
      hotspot: { x: 16, y: 32 },
      actionPoint: { x: 16, y: 16 },
      hitbox: { x: 0, y: 0, width: 32, height: 32 }
    };
    updateAnimation(activeAnimation.id, {
      frames: [...activeAnimation.frames, newFrame]
    });
  };

  // Preview Loop
  useEffect(() => {
    let interval: number;
    if (isPlaying && activeAnimation && activeAnimation.frames.length > 0) {
      interval = window.setInterval(() => {
        setPreviewFrame(c => (c + 1) % activeAnimation.frames.length);
      }, (activeAnimation.frames[previewFrame]?.duration || 0.1) * 1000);
    }
    return () => clearInterval(interval);
  }, [isPlaying, activeAnimation, previewFrame]);

  // Drawing
  useEffect(() => {
    // Main Selection Canvas
    if (canvasRef.current && imageUrl) {
      const ctx = canvasRef.current.getContext('2d');
      const img = new Image();
      img.src = imageUrl;
      img.onload = () => {
        if (!ctx) return;
        ctx.clearRect(0, 0, canvasRef.current!.width, canvasRef.current!.height);
        ctx.drawImage(img, 0, 0);

        // Draw frames overlay
        if (activeAnimation) {
          activeAnimation.frames.forEach((f, idx) => {
             ctx.strokeStyle = idx === previewFrame ? '#e94560' : '#ffffff88';
             ctx.lineWidth = 2;
             ctx.strokeRect(f.x, f.y, f.width, f.height);
             
             // Draw hotspot
             ctx.fillStyle = '#0f0';
             ctx.fillRect(f.x + f.hotspot.x - 2, f.y + f.hotspot.y - 2, 4, 4);
          });
        }
      };
    }

    // Preview Canvas
    if (previewCanvasRef.current && imageUrl && activeAnimation && activeAnimation.frames.length > 0) {
      const ctx = previewCanvasRef.current.getContext('2d');
      const img = new Image();
      img.src = imageUrl;
      const f = activeAnimation.frames[previewFrame];
      if (f && ctx) {
        img.onload = () => {
            ctx.clearRect(0, 0, previewCanvasRef.current!.width, previewCanvasRef.current!.height);
            // Center the sprite in the preview
            const destX = (previewCanvasRef.current!.width / 2) - f.hotspot.x;
            const destY = (previewCanvasRef.current!.height / 2) - f.hotspot.y; // Align bottom of sprite to center? No, usually hotspot is anchor.
            
            // Draw floor line for reference
            ctx.strokeStyle = '#444';
            ctx.beginPath();
            ctx.moveTo(0, previewCanvasRef.current!.height / 2);
            ctx.lineTo(previewCanvasRef.current!.width, previewCanvasRef.current!.height/2);
            ctx.stroke();

            // Draw Sprite
            ctx.drawImage(img, f.x, f.y, f.width, f.height, destX, destY, f.width, f.height);
        }
      }
    }
  }, [imageUrl, activeAnimation, previewFrame, imageSize]);


  return (
    <div className="flex h-full flex-col">
      <div className="flex-1 flex overflow-hidden">
        {/* Left Sidebar: Animations */}
        <div className="w-64 bg-slate-800 border-r border-slate-700 p-4 flex flex-col gap-4">
          <div>
            <label className="text-xs font-bold text-slate-400">SPRITE NAME</label>
            <Input value={data.name} onChange={e => setData({...data, name: e.target.value})} className="w-full" />
          </div>
          
          <div className="flex-1 overflow-y-auto">
            <div className="flex justify-between items-center mb-2">
              <h3 className="text-sm font-bold text-slate-300">ANIMATIONS</h3>
              <button onClick={addAnimation} className="p-1 hover:bg-slate-700 rounded"><Plus size={16} /></button>
            </div>
            <div className="flex flex-col gap-1">
              {data.animations.map(anim => (
                <button
                  key={anim.id}
                  onClick={() => setActiveAnimId(anim.id)}
                  className={`text-left px-3 py-2 text-sm rounded ${activeAnimId === anim.id ? 'bg-surge-600 text-white' : 'hover:bg-slate-700 text-slate-300'}`}
                >
                  {anim.name}
                </button>
              ))}
            </div>
          </div>
          
          <div className="border-t border-slate-700 pt-4">
             <h3 className="text-xs font-bold text-slate-400 mb-2">OUTPUT PREVIEW</h3>
             <textarea 
                readOnly 
                value={generateSpriteScript(data)} 
                className="w-full h-32 bg-slate-900 text-xs font-mono p-2 rounded resize-none text-slate-400 focus:outline-none"
             />
          </div>
        </div>

        {/* Center: Canvas & Frames */}
        <div className="flex-1 flex flex-col bg-slate-900 overflow-hidden">
           <div className="h-12 border-b border-slate-700 flex items-center px-4 justify-between bg-slate-800">
              <div className="flex items-center gap-4">
                  <h2 className="font-bold">{activeAnimation?.name || 'Select Animation'}</h2>
                  {activeAnimation && (
                      <Input 
                        value={activeAnimation.name} 
                        onChange={(e) => updateAnimation(activeAnimation.id, { name: e.target.value })} 
                        className="w-32"
                      />
                  )}
              </div>
              <div className="flex items-center gap-2">
                 <label className="cursor-pointer flex items-center gap-2 bg-slate-700 hover:bg-slate-600 px-3 py-1 rounded text-sm transition-colors">
                    <ImageIcon size={16} />
                    <span>Upload Sheet</span>
                    <input type="file" accept="image/*" onChange={handleImageUpload} className="hidden" />
                 </label>
              </div>
           </div>

           <div className="flex-1 overflow-auto p-8 flex justify-center items-start bg-[url('https://www.transparenttextures.com/patterns/dark-matter.png')]">
              {imageUrl ? (
                  <div className="relative shadow-2xl border border-slate-700">
                      <canvas 
                        ref={canvasRef} 
                        width={imageSize.width} 
                        height={imageSize.height}
                        className="max-w-none cursor-crosshair"
                      />
                  </div>
              ) : (
                  <div className="text-slate-500 flex flex-col items-center justify-center h-full">
                      <ImageIcon size={48} className="mb-4 opacity-50" />
                      <p>Upload a spritesheet to begin</p>
                  </div>
              )}
           </div>
           
           {/* Bottom: Frame Timeline/Editor */}
           {activeAnimation && (
               <div className="h-64 bg-slate-800 border-t border-slate-700 flex">
                  {/* Frame List */}
                  <div className="w-1/2 p-4 border-r border-slate-700 overflow-y-auto">
                      <div className="flex justify-between items-center mb-2">
                          <h4 className="text-xs font-bold text-slate-400">FRAMES ({activeAnimation.frames.length})</h4>
                          <button onClick={addFrame} className="text-xs bg-surge-600 px-2 py-1 rounded hover:bg-surge-500">Add Frame</button>
                      </div>
                      <div className="space-y-2">
                          {activeAnimation.frames.map((frame, idx) => (
                             <div key={frame.id} className={`p-2 rounded bg-slate-900 border ${previewFrame === idx ? 'border-surge-600' : 'border-slate-700'} text-xs grid grid-cols-6 gap-2 items-center`}>
                                 <div className="font-bold text-slate-400">#{idx}</div>
                                 <Input label="X" type="number" value={frame.x} onChange={e => {
                                     const newFrames = [...activeAnimation.frames];
                                     newFrames[idx].x = Number(e.target.value);
                                     updateAnimation(activeAnimation.id, { frames: newFrames });
                                 }} />
                                 <Input label="Y" type="number" value={frame.y} onChange={e => {
                                     const newFrames = [...activeAnimation.frames];
                                     newFrames[idx].y = Number(e.target.value);
                                     updateAnimation(activeAnimation.id, { frames: newFrames });
                                 }} />
                                 <Input label="W" type="number" value={frame.width} onChange={e => {
                                     const newFrames = [...activeAnimation.frames];
                                     newFrames[idx].width = Number(e.target.value);
                                     updateAnimation(activeAnimation.id, { frames: newFrames });
                                 }} />
                                 <Input label="H" type="number" value={frame.height} onChange={e => {
                                     const newFrames = [...activeAnimation.frames];
                                     newFrames[idx].height = Number(e.target.value);
                                     updateAnimation(activeAnimation.id, { frames: newFrames });
                                 }} />
                                 <Input label="Dur" type="number" step="0.05" value={frame.duration} onChange={e => {
                                     const newFrames = [...activeAnimation.frames];
                                     newFrames[idx].duration = Number(e.target.value);
                                     updateAnimation(activeAnimation.id, { frames: newFrames });
                                 }} />
                             </div>
                          ))}
                      </div>
                  </div>

                  {/* Animation Preview */}
                  <div className="w-1/2 p-4 flex flex-col items-center justify-center bg-slate-850">
                      <div className="w-full flex justify-between mb-2">
                         <span className="text-xs font-bold text-slate-400">PREVIEW</span>
                         <button onClick={() => setIsPlaying(!isPlaying)} className="text-surge-500 hover:text-white">
                            {isPlaying ? <Pause size={20}/> : <Play size={20}/>}
                         </button>
                      </div>
                      <div className="border border-slate-600 bg-slate-900 w-full flex-1 flex items-center justify-center rounded">
                          <canvas ref={previewCanvasRef} width={200} height={150} />
                      </div>
                      <div className="mt-2 text-xs text-slate-500">
                          Frame: {previewFrame + 1} / {activeAnimation.frames.length}
                      </div>
                  </div>
               </div>
           )}
        </div>
      </div>
    </div>
  );
};
