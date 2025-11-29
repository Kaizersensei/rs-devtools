import React, { useState, useRef, useEffect } from 'react';
import { BricksetData, BrickType, BrickMechanic, Brick } from '../types';
import { generateBricksetScript } from '../utils/scriptGenerators';
import { Input } from './shared/Input';
import { Image as ImageIcon, Grid, MousePointer2, PaintBucket, Play } from 'lucide-react';

export const BricksetEditor: React.FC = () => {
  const [data, setData] = useState<BricksetData>({
    name: 'MyBrickset',
    imagePath: 'tiles.png',
    tileWidth: 32,
    tileHeight: 32,
    bricks: {}
  });

  const [imageUrl, setImageUrl] = useState<string | null>(null);
  const [imageSize, setImageSize] = useState({ width: 0, height: 0 });
  
  // Tools
  const [activeToolMode, setActiveToolMode] = useState<'paint' | 'select'>('paint');
  const [selectedPhysics, setSelectedPhysics] = useState<BrickType>(BrickType.SOLID);
  const [selectedBrickId, setSelectedBrickId] = useState<number | null>(null);
  const [showGrid, setShowGrid] = useState(true);
  
  const canvasRef = useRef<HTMLCanvasElement>(null);

  const handleImageUpload = (e: React.ChangeEvent<HTMLInputElement>) => {
    const file = e.target.files?.[0];
    if (file) {
      const url = URL.createObjectURL(file);
      const img = new Image();
      img.onload = () => {
        setImageSize({ width: img.width, height: img.height });
        setImageUrl(url);
        setData(prev => ({ ...prev, imagePath: file.name }));
      };
      img.src = url;
    }
  };

  const getBrickId = (col: number, row: number) => {
      const cols = Math.floor(imageSize.width / data.tileWidth);
      return (row * cols) + col; 
  };

  const handleCanvasClick = (e: React.MouseEvent<HTMLCanvasElement>) => {
    if (!canvasRef.current || !imageUrl) return;
    
    const rect = canvasRef.current.getBoundingClientRect();
    const x = e.clientX - rect.left;
    const y = e.clientY - rect.top;
    
    // Bounds check
    if (x > imageSize.width || y > imageSize.height) return;

    const col = Math.floor(x / data.tileWidth);
    const row = Math.floor(y / data.tileHeight);
    const id = getBrickId(col, row);

    if (activeToolMode === 'paint') {
        setData(prev => {
            const newBricks = { ...prev.bricks };
            const existing = newBricks[id] || { id, type: BrickType.EMPTY };
            
            // Toggle logic for paint
            if (existing.type === selectedPhysics) {
                 existing.type = BrickType.EMPTY;
            } else {
                 existing.type = selectedPhysics;
            }

            // Cleanup if empty and no other props
            if (existing.type === BrickType.EMPTY && !existing.mechanic && !existing.priority && existing.nextBrickId === undefined) {
                delete newBricks[id];
            } else {
                newBricks[id] = existing;
            }
            return { ...prev, bricks: newBricks };
        });
    } else {
        // Select Mode
        setSelectedBrickId(id);
    }
  };

  // Update specific brick property
  const updateBrick = (id: number, updates: Partial<Brick>) => {
      setData(prev => {
          const newBricks = { ...prev.bricks };
          const existing = newBricks[id] || { id, type: BrickType.EMPTY };
          newBricks[id] = { ...existing, ...updates };
          return { ...prev, bricks: newBricks };
      });
  };

  const getSelectedBrick = (): Brick | undefined => {
      if (selectedBrickId === null) return undefined;
      return data.bricks[selectedBrickId] || { id: selectedBrickId, type: BrickType.EMPTY };
  };

  // Rendering
  useEffect(() => {
    if (canvasRef.current && imageUrl) {
        const ctx = canvasRef.current.getContext('2d');
        const img = new Image();
        img.src = imageUrl;
        img.onload = () => {
            if (!ctx) return;
            ctx.clearRect(0, 0, canvasRef.current!.width, canvasRef.current!.height);
            ctx.drawImage(img, 0, 0);

            const cols = Math.floor(imageSize.width / data.tileWidth);
            const rows = Math.floor(imageSize.height / data.tileHeight);

            // Draw Grid
            if (showGrid) {
                ctx.beginPath();
                ctx.strokeStyle = 'rgba(255, 255, 255, 0.2)';
                ctx.lineWidth = 1;
                
                for (let i = 0; i <= cols; i++) {
                    ctx.moveTo(i * data.tileWidth, 0);
                    ctx.lineTo(i * data.tileWidth, imageSize.height);
                }
                for (let j = 0; j <= rows; j++) {
                    ctx.moveTo(0, j * data.tileHeight);
                    ctx.lineTo(imageSize.width, j * data.tileHeight);
                }
                ctx.stroke();
            }

            // Draw Overlays
            Object.values(data.bricks).forEach((brick: Brick) => {
                const id = brick.id;
                const r = Math.floor(id / cols);
                const c = id % cols;
                const x = c * data.tileWidth;
                const y = r * data.tileHeight;

                // Physics Color
                if (brick.type !== BrickType.EMPTY) {
                    ctx.fillStyle = getTypeColor(brick.type);
                    ctx.fillRect(x + 2, y + 2, data.tileWidth - 4, data.tileHeight - 4);
                }

                // Priority Border
                if (brick.priority) {
                    ctx.strokeStyle = '#fbbf24'; // Amber
                    ctx.lineWidth = 2;
                    ctx.strokeRect(x + 1, y + 1, data.tileWidth - 2, data.tileHeight - 2);
                }

                // Selection Highlight
                if (selectedBrickId === id) {
                    ctx.strokeStyle = '#fff';
                    ctx.lineWidth = 2;
                    ctx.setLineDash([4, 2]);
                    ctx.strokeRect(x, y, data.tileWidth, data.tileHeight);
                    ctx.setLineDash([]);
                }

                // Indicators
                // Animation
                if (brick.nextBrickId !== undefined) {
                    ctx.fillStyle = '#fff';
                    ctx.beginPath();
                    ctx.arc(x + data.tileWidth - 6, y + 6, 3, 0, Math.PI * 2);
                    ctx.fill();
                }
                
                // Mechanic
                if (brick.mechanic && brick.mechanic !== BrickMechanic.NONE) {
                    ctx.fillStyle = '#3b82f6';
                    ctx.font = 'bold 10px sans-serif';
                    ctx.fillText('M', x + 2, y + data.tileHeight - 2);
                }
            });
        };
    }
  }, [imageUrl, data, showGrid, imageSize, selectedBrickId]);

  const getTypeColor = (p: BrickType) => {
      switch(p) {
          case BrickType.SOLID: return 'rgba(233, 69, 96, 0.4)'; // Red
          case BrickType.TOP_SOLID: return 'rgba(83, 52, 131, 0.4)'; // Purple
          default: return 'rgba(255, 255, 0, 0.4)'; // Slopes
      }
  };

  const currentBrick = getSelectedBrick();

  return (
    <div className="flex h-full">
        {/* Left: Settings & Tools */}
        <div className="w-72 bg-slate-800 border-r border-slate-700 flex flex-col">
            <div className="p-4 border-b border-slate-700">
                <h2 className="font-bold text-slate-100 mb-2">Brickset Settings</h2>
                <div className="space-y-3">
                    <Input label="Name" value={data.name} onChange={e => setData({...data, name: e.target.value})} />
                    <div className="grid grid-cols-2 gap-2">
                        <Input label="W" type="number" value={data.tileWidth} onChange={e => setData({...data, tileWidth: Number(e.target.value)})} />
                        <Input label="H" type="number" value={data.tileHeight} onChange={e => setData({...data, tileHeight: Number(e.target.value)})} />
                    </div>
                </div>
            </div>

            <div className="flex-1 overflow-y-auto">
                {/* Tools Section */}
                <div className="p-4 border-b border-slate-700">
                    <h3 className="text-xs font-bold text-slate-400 mb-2">TOOLS</h3>
                    <div className="flex gap-2 mb-4">
                        <button 
                            onClick={() => setActiveToolMode('select')}
                            className={`flex-1 py-2 rounded text-xs font-bold flex items-center justify-center gap-2 ${activeToolMode === 'select' ? 'bg-surge-600 text-white' : 'bg-slate-700 text-slate-300'}`}
                        >
                            <MousePointer2 size={14} /> Select
                        </button>
                        <button 
                            onClick={() => setActiveToolMode('paint')}
                            className={`flex-1 py-2 rounded text-xs font-bold flex items-center justify-center gap-2 ${activeToolMode === 'paint' ? 'bg-surge-600 text-white' : 'bg-slate-700 text-slate-300'}`}
                        >
                            <PaintBucket size={14} /> Paint
                        </button>
                    </div>

                    {activeToolMode === 'paint' && (
                        <div className="grid grid-cols-2 gap-2">
                            {Object.values(BrickType).filter(p => p !== BrickType.EMPTY).map(type => (
                                <button
                                    key={type}
                                    onClick={() => setSelectedPhysics(type)}
                                    className={`p-2 text-xs rounded border capitalize text-center ${selectedPhysics === type ? 'bg-slate-600 border-surge-500 text-white shadow' : 'bg-slate-900 border-slate-700 text-slate-400 hover:bg-slate-700'}`}
                                >
                                    {type.replace('_', ' ')}
                                </button>
                            ))}
                        </div>
                    )}
                </div>

                {/* Inspector Section */}
                {activeToolMode === 'select' && currentBrick && (
                    <div className="p-4 bg-slate-850 animate-in fade-in slide-in-from-left-4">
                        <div className="flex justify-between items-center mb-3">
                            <h3 className="text-xs font-bold text-surge-500">BRICK ID: {currentBrick.id}</h3>
                        </div>
                        
                        <div className="space-y-4">
                            <div>
                                <label className="text-xs text-slate-400 font-medium block mb-1">PHYSICS TYPE</label>
                                <select 
                                    className="w-full bg-slate-900 border border-slate-700 rounded text-sm px-2 py-1 focus:outline-none focus:border-surge-600"
                                    value={currentBrick.type}
                                    onChange={(e) => updateBrick(currentBrick.id, { type: e.target.value as BrickType })}
                                >
                                    {Object.values(BrickType).map(t => (
                                        <option key={t} value={t}>{t}</option>
                                    ))}
                                </select>
                            </div>

                            <div>
                                <label className="text-xs text-slate-400 font-medium block mb-1">MECHANIC</label>
                                <select 
                                    className="w-full bg-slate-900 border border-slate-700 rounded text-sm px-2 py-1 focus:outline-none focus:border-surge-600"
                                    value={currentBrick.mechanic || BrickMechanic.NONE}
                                    onChange={(e) => updateBrick(currentBrick.id, { mechanic: e.target.value as BrickMechanic })}
                                >
                                    {Object.values(BrickMechanic).map(m => (
                                        <option key={m} value={m}>{m}</option>
                                    ))}
                                </select>
                            </div>

                            <label className="flex items-center gap-2 text-sm text-slate-200 cursor-pointer bg-slate-900 p-2 rounded border border-slate-700">
                                <input 
                                    type="checkbox" 
                                    checked={currentBrick.priority || false}
                                    onChange={(e) => updateBrick(currentBrick.id, { priority: e.target.checked })}
                                />
                                Foreground Priority
                            </label>

                            <div className="p-3 bg-slate-900 rounded border border-slate-700">
                                <label className="text-xs text-slate-400 font-bold mb-2 flex items-center gap-2">
                                    <Play size={10} /> ANIMATION CHAIN
                                </label>
                                <div className="grid grid-cols-2 gap-2">
                                    <Input 
                                        label="Next ID" 
                                        type="number" 
                                        value={currentBrick.nextBrickId ?? ''} 
                                        onChange={e => updateBrick(currentBrick.id, { nextBrickId: e.target.value ? Number(e.target.value) : undefined })} 
                                        placeholder="None"
                                    />
                                    <Input 
                                        label="Delay (s)" 
                                        type="number" 
                                        step="0.1" 
                                        value={currentBrick.animationDelay ?? ''} 
                                        onChange={e => updateBrick(currentBrick.id, { animationDelay: e.target.value ? Number(e.target.value) : undefined })} 
                                    />
                                </div>
                            </div>
                        </div>
                    </div>
                )}
                {activeToolMode === 'select' && !currentBrick && (
                     <div className="p-8 text-center text-slate-500 text-sm">
                        Click a tile on the canvas to edit its properties.
                     </div>
                )}
            </div>

            <div className="p-4 border-t border-slate-700">
                <h3 className="text-xs font-bold text-slate-400 mb-2">GENERATED SCRIPT</h3>
                <textarea 
                    className="w-full h-24 bg-slate-900 text-xs font-mono p-2 rounded text-slate-400 resize-none focus:outline-none"
                    readOnly
                    value={generateBricksetScript(data)}
                />
            </div>
        </div>

        {/* Center: Canvas */}
        <div className="flex-1 flex flex-col bg-slate-900 overflow-hidden">
            <div className="h-12 border-b border-slate-700 flex items-center justify-between px-4 bg-slate-800">
                <div className="flex items-center gap-3">
                    <button 
                        onClick={() => setShowGrid(!showGrid)} 
                        className={`p-2 rounded transition-colors ${showGrid ? 'bg-surge-600 text-white' : 'bg-slate-700 text-slate-400 hover:text-white'}`}
                        title="Toggle Grid"
                    >
                        <Grid size={18} />
                    </button>
                    <span className="text-sm text-slate-400 border-l border-slate-700 pl-3">
                        Mode: <span className="font-bold text-white uppercase">{activeToolMode}</span>
                    </span>
                    {activeToolMode === 'paint' && (
                        <span className="text-sm text-slate-400">
                             Tool: <span className="font-bold text-surge-400 uppercase">{selectedPhysics.replace('_', ' ')}</span>
                        </span>
                    )}
                </div>
                <label className="cursor-pointer flex items-center gap-2 bg-slate-700 hover:bg-slate-600 px-3 py-1 rounded text-sm transition-colors text-white shadow-sm">
                    <ImageIcon size={16} />
                    <span>Import Tileset</span>
                    <input type="file" accept="image/*" onChange={handleImageUpload} className="hidden" />
                </label>
            </div>

            <div className="flex-1 overflow-auto p-8 flex justify-center items-start bg-[url('https://www.transparenttextures.com/patterns/dark-matter.png')]">
                {imageUrl ? (
                    <div className="relative shadow-2xl border border-slate-700 bg-slate-800">
                        <canvas 
                            ref={canvasRef}
                            width={imageSize.width}
                            height={imageSize.height}
                            onClick={handleCanvasClick}
                            className={`max-w-none ${activeToolMode === 'paint' ? 'cursor-crosshair' : 'cursor-default'}`}
                        />
                    </div>
                ) : (
                    <div className="text-slate-500 flex flex-col items-center justify-center h-full animate-pulse">
                        <ImageIcon size={48} className="mb-4 opacity-50" />
                        <p>Upload a tileset image to start</p>
                    </div>
                )}
            </div>
        </div>
    </div>
  );
};