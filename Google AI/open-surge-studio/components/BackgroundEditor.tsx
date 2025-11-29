import React, { useState, useEffect, useRef } from 'react';
import { BackgroundData, BgLayer } from '../types';
import { generateBackgroundScript } from '../utils/scriptGenerators';
import { Input } from './shared/Input';
import { Layers, Plus, Trash2, ArrowUp, ArrowDown, Image as ImageIcon } from 'lucide-react';

export const BackgroundEditor: React.FC = () => {
  const [data, setData] = useState<BackgroundData>({
    name: 'SkyLevel',
    layers: []
  });
  const [selectedLayerId, setSelectedLayerId] = useState<string | null>(null);
  
  // For rendering previews of uploaded images
  const [previewUrls, setPreviewUrls] = useState<Record<string, string>>({});

  const addLayer = () => {
    const newLayer: BgLayer = {
      id: crypto.randomUUID(),
      imagePath: 'bg_layer.png',
      parallaxX: 0.5,
      parallaxY: 1.0,
      autoScrollX: 0,
      autoScrollY: 0,
      repeatX: true,
      repeatY: false,
      yOffset: 0,
      zIndex: data.layers.length
    };
    setData(prev => ({ ...prev, layers: [newLayer, ...prev.layers] })); // Add to top
    setSelectedLayerId(newLayer.id);
  };

  const updateLayer = (id: string, updates: Partial<BgLayer>) => {
    setData(prev => ({
      ...prev,
      layers: prev.layers.map(l => l.id === id ? { ...l, ...updates } : l)
    }));
  };

  const removeLayer = (id: string) => {
    setData(prev => ({
      ...prev,
      layers: prev.layers.filter(l => l.id !== id)
    }));
    if (selectedLayerId === id) setSelectedLayerId(null);
  };

  const handleLayerImageUpload = (id: string, e: React.ChangeEvent<HTMLInputElement>) => {
     const file = e.target.files?.[0];
     if (file) {
         const url = URL.createObjectURL(file);
         setPreviewUrls(prev => ({ ...prev, [id]: url }));
         updateLayer(id, { imagePath: file.name });
     }
  };

  const selectedLayer = data.layers.find(l => l.id === selectedLayerId);

  // Parallax Simulation
  const canvasRef = useRef<HTMLCanvasElement>(null);
  const [offset, setOffset] = useState(0);

  useEffect(() => {
    let animId: number;
    const animate = () => {
        setOffset(prev => prev + 1);
        animId = requestAnimationFrame(animate);
    };
    animId = requestAnimationFrame(animate);
    return () => cancelAnimationFrame(animId);
  }, []);

  useEffect(() => {
      if (canvasRef.current) {
          const ctx = canvasRef.current.getContext('2d');
          if (!ctx) return;
          const w = canvasRef.current.width;
          const h = canvasRef.current.height;

          // Sky gradient background
          const grad = ctx.createLinearGradient(0,0,0, h);
          grad.addColorStop(0, '#87CEEB');
          grad.addColorStop(1, '#E0F7FA');
          ctx.fillStyle = grad;
          ctx.fillRect(0,0,w,h);

          // Draw Layers (Reverse order for painter's alg if zIndex 0 is back)
          // Actually user list is usually Top to Bottom visually, so standard mapping
          const sorted = [...data.layers].sort((a,b) => a.zIndex - b.zIndex);
          
          sorted.forEach(layer => {
              const url = previewUrls[layer.id];
              if (url) {
                  const img = new Image();
                  img.src = url;
                  // Note: simple draw, not true loaded check for this animation frame loop
                  // In real app, pre-load images.
                  if (img.complete) {
                     // Calculate position based on parallax and offset
                     // Simulated Camera movement: Camera moves right (offset increases)
                     // Layer moves left: -offset * parallax
                     // Plus autoScroll: layer.autoScrollX * time (simplified here)
                     
                     let xPos = -(offset * layer.parallaxX * 0.5) % img.width;
                     // Handle repeat
                     if (layer.repeatX) {
                         // Draw multiple times to fill screen
                         for (let i = -1; i < (w / img.width) + 1; i++) {
                             ctx.drawImage(img, xPos + (i * img.width), layer.yOffset + (h - img.height)); // Align bottom usually
                         }
                     } else {
                         ctx.drawImage(img, xPos, layer.yOffset);
                     }
                  }
              } else {
                  // Placeholder for missing image
                  ctx.fillStyle = `rgba(0,0,0,${0.1 + (layer.zIndex * 0.1)})`;
                  ctx.fillRect(10 + layer.zIndex * 20, 100, 50, 50);
                  ctx.fillStyle = '#000';
                  ctx.fillText(layer.imagePath, 10 + layer.zIndex * 20, 120);
              }
          });
      }
  }, [data, offset, previewUrls]);


  return (
    <div className="flex h-full">
        {/* Left: Layer Stack */}
        <div className="w-72 bg-slate-800 border-r border-slate-700 flex flex-col">
            <div className="p-4 border-b border-slate-700">
                 <Input label="Background Name" value={data.name} onChange={e => setData({...data, name: e.target.value})} />
            </div>
            <div className="flex-1 overflow-y-auto p-2 space-y-2">
                <div className="flex justify-between items-center px-2">
                    <span className="text-xs font-bold text-slate-400">LAYERS</span>
                    <button onClick={addLayer} className="p-1 bg-surge-600 rounded hover:bg-surge-500"><Plus size={14}/></button>
                </div>
                {data.layers.map((layer, index) => (
                    <div 
                        key={layer.id}
                        onClick={() => setSelectedLayerId(layer.id)}
                        className={`p-3 rounded border flex items-center gap-3 cursor-pointer transition-colors ${selectedLayerId === layer.id ? 'bg-slate-700 border-surge-600' : 'bg-slate-900 border-slate-700 hover:border-slate-500'}`}
                    >
                        <div className="w-10 h-10 bg-slate-800 rounded overflow-hidden flex items-center justify-center border border-slate-600">
                            {previewUrls[layer.id] ? <img src={previewUrls[layer.id]} className="w-full h-full object-cover" alt="" /> : <Layers size={16} className="text-slate-500" />}
                        </div>
                        <div className="flex-1 overflow-hidden">
                            <div className="text-sm font-bold truncate text-slate-200">{layer.imagePath}</div>
                            <div className="text-xs text-slate-500">Z: {layer.zIndex} | P: {layer.parallaxX}</div>
                        </div>
                        <button onClick={(e) => { e.stopPropagation(); removeLayer(layer.id); }} className="text-slate-500 hover:text-red-400">
                            <Trash2 size={14} />
                        </button>
                    </div>
                ))}
            </div>
            
             <div className="p-4 border-t border-slate-700">
                <h3 className="text-xs font-bold text-slate-400 mb-2">SCRIPT</h3>
                <textarea 
                    className="w-full h-32 bg-slate-900 text-xs font-mono p-2 rounded text-slate-400 resize-none focus:outline-none"
                    readOnly
                    value={generateBackgroundScript(data)}
                />
            </div>
        </div>

        {/* Center: Properties & Preview */}
        <div className="flex-1 flex flex-col bg-slate-900">
            {/* Properties Toolbar */}
            <div className="h-auto border-b border-slate-700 bg-slate-800 p-4">
                {selectedLayer ? (
                    <div className="grid grid-cols-4 gap-4">
                         <div className="col-span-1">
                             <label className="text-xs font-bold text-slate-400 block mb-1">IMAGE SOURCE</label>
                             <label className="flex items-center justify-center w-full bg-slate-700 hover:bg-slate-600 border border-slate-600 rounded py-2 cursor-pointer text-xs transition-colors">
                                <ImageIcon size={14} className="mr-2"/> Change Image
                                <input type="file" className="hidden" accept="image/*" onChange={(e) => handleLayerImageUpload(selectedLayer.id, e)} />
                             </label>
                         </div>
                         <div className="col-span-3 grid grid-cols-4 gap-4">
                             <Input label="Parallax X" type="number" step="0.1" value={selectedLayer.parallaxX} onChange={e => updateLayer(selectedLayer.id, { parallaxX: parseFloat(e.target.value)})} />
                             <Input label="Parallax Y" type="number" step="0.1" value={selectedLayer.parallaxY} onChange={e => updateLayer(selectedLayer.id, { parallaxY: parseFloat(e.target.value)})} />
                             <Input label="AutoScroll X" type="number" step="1" value={selectedLayer.autoScrollX} onChange={e => updateLayer(selectedLayer.id, { autoScrollX: parseFloat(e.target.value)})} />
                             <Input label="AutoScroll Y" type="number" step="1" value={selectedLayer.autoScrollY} onChange={e => updateLayer(selectedLayer.id, { autoScrollY: parseFloat(e.target.value)})} />
                             <Input label="Offset Y" type="number" value={selectedLayer.yOffset} onChange={e => updateLayer(selectedLayer.id, { yOffset: parseFloat(e.target.value)})} />
                             <div className="flex flex-col gap-1 pt-6">
                                <label className="flex items-center text-sm gap-2">
                                    <input type="checkbox" checked={selectedLayer.repeatX} onChange={e => updateLayer(selectedLayer.id, { repeatX: e.target.checked })} />
                                    Repeat X
                                </label>
                             </div>
                              <div className="flex flex-col gap-1 pt-6">
                                <label className="flex items-center text-sm gap-2">
                                    <input type="checkbox" checked={selectedLayer.repeatY} onChange={e => updateLayer(selectedLayer.id, { repeatY: e.target.checked })} />
                                    Repeat Y
                                </label>
                             </div>
                             <Input label="Z-Index" type="number" value={selectedLayer.zIndex} onChange={e => updateLayer(selectedLayer.id, { zIndex: parseInt(e.target.value)})} />
                         </div>
                    </div>
                ) : (
                    <div className="text-slate-500 text-sm flex items-center justify-center h-full">Select a layer to edit properties</div>
                )}
            </div>

            {/* Preview */}
            <div className="flex-1 relative overflow-hidden bg-black">
                <canvas ref={canvasRef} width={800} height={450} className="w-full h-full object-contain" />
                <div className="absolute top-2 right-2 bg-black/50 text-white text-xs px-2 py-1 rounded">Parallax Simulation Preview</div>
            </div>
        </div>
    </div>
  );
};
