
import React, { useState, useCallback } from 'react';
import { ProjectData, Animation, Frame, UploadedImage, EditorTool, CollisionBox } from './types';
import { generateGodotTSCN, downloadFile } from './utils/exportService';
import { OPENBOR_TEMPLATE } from './utils/templateData';
import Viewport from './components/Viewport';
import Timeline from './components/Timeline';
import { FolderOpen, Download, Play, Square, MousePointer2, Crosshair, BoxSelect, Upload, FileJson } from 'lucide-react';
import { DEFAULT_FRAME_DURATION, ZOOM_LEVELS } from './constants';

const App: React.FC = () => {
  // --- State ---
  // Initialize with the OpenBOR Template
  const [project, setProject] = useState<ProjectData>(OPENBOR_TEMPLATE);

  const [activeAnimId, setActiveAnimId] = useState<string>(OPENBOR_TEMPLATE.animations[0].id);
  const [activeFrameIndex, setActiveFrameIndex] = useState<number>(0);
  const [tool, setTool] = useState<EditorTool>('select');
  const [zoomIndex, setZoomIndex] = useState(2); // Start at 2x

  // --- Derived ---
  const activeAnim = project.animations.find(a => a.id === activeAnimId);
  const activeFrame = activeAnim?.frames[activeFrameIndex];
  const activeImage = activeFrame ? project.images[activeFrame.imageId] : undefined;

  // --- Actions ---

  const handleImageUpload = (e: React.ChangeEvent<HTMLInputElement>) => {
    if (e.target.files) {
      const newImages = { ...project.images };
      Array.from(e.target.files).forEach((file: File) => {
        const url = URL.createObjectURL(file);
        const img = new Image();
        img.src = url;
        img.onload = () => {
          const id = crypto.randomUUID();
          newImages[id] = {
            id,
            url,
            name: file.name,
            width: img.width,
            height: img.height
          };
          setProject(prev => ({ ...prev, images: newImages }));
        };
      });
    }
  };

  const handleNewProject = () => {
     if(confirm("Start new empty project? Unsaved changes will be lost.")) {
        setProject({
            name: 'NewCharacter',
            animations: [
              { id: 'anim_1', name: 'IDLE', isLooping: true, frames: [] }
            ],
            images: {}
        });
        setActiveAnimId('anim_1');
        setActiveFrameIndex(0);
     }
  }

  const handleLoadTemplate = () => {
      if(confirm("Reset to OpenBOR Template? Unsaved changes will be lost.")) {
          setProject(OPENBOR_TEMPLATE);
          setActiveAnimId(OPENBOR_TEMPLATE.animations[0].id);
          setActiveFrameIndex(0);
      }
  }

  const addFrame = () => {
    if (!activeAnim) return;
    const newFrame: Frame = {
      id: crypto.randomUUID(),
      imageId: '', // User must drop/select an image later
      duration: DEFAULT_FRAME_DURATION,
      offset: { x: 0, y: 0 },
      boxes: []
    };
    
    // Auto-inherit offset from previous frame if exists
    if (activeAnim.frames.length > 0) {
        newFrame.offset = { ...activeAnim.frames[activeAnim.frames.length - 1].offset };
    }

    updateAnimation(activeAnim.id, {
      ...activeAnim,
      frames: [...activeAnim.frames, newFrame]
    });
    setActiveFrameIndex(activeAnim.frames.length); // Select new frame
  };

  const updateAnimation = (id: string, updated: Animation) => {
    setProject(prev => ({
      ...prev,
      animations: prev.animations.map(a => a.id === id ? updated : a)
    }));
  };

  const updateFrame = (updatedFrame: Frame) => {
    if (!activeAnim) return;
    const updatedFrames = [...activeAnim.frames];
    updatedFrames[activeFrameIndex] = updatedFrame;
    updateAnimation(activeAnim.id, { ...activeAnim, frames: updatedFrames });
  };

  const handleExport = () => {
    const tscn = generateGodotTSCN(project);
    downloadFile(`${project.name}.tscn`, tscn);
  };

  const assignImageToFrame = (imageId: string) => {
    if (!activeFrame) return;
    const img = project.images[imageId];
    let newOffset = activeFrame.offset;
    
    // If offset is 0,0, try to center it horizontally and put pivot at bottom for standard OpenBOR feel
    if (newOffset.x === 0 && newOffset.y === 0 && img) {
        newOffset = { x: Math.floor(img.width / 2), y: img.height };
    }

    updateFrame({ ...activeFrame, imageId, offset: newOffset });
  };
  
  // --- UI Components ---

  return (
    <div className="flex flex-col h-full bg-zinc-950 text-zinc-100 font-sans">
      
      {/* Header */}
      <header className="h-12 bg-zinc-900 border-b border-zinc-800 flex items-center justify-between px-4 shrink-0">
        <div className="flex items-center gap-2">
          <div className="bg-indigo-600 p-1 rounded"><BoxSelect size={18} /></div>
          <h1 className="font-bold text-sm tracking-wide">DENSETSU <span className="text-zinc-500 font-normal">Asset Editor</span></h1>
        </div>
        
        <div className="flex items-center gap-3">
           <button onClick={handleLoadTemplate} className="text-xs text-zinc-400 hover:text-white flex items-center gap-1">
             <FileJson size={12} /> Reset to Template
           </button>
           <div className="h-4 w-px bg-zinc-700 mx-1"></div>
           <input 
             className="bg-zinc-800 border border-zinc-700 text-xs px-2 py-1 rounded w-32"
             value={project.name}
             onChange={(e) => setProject({...project, name: e.target.value})}
             placeholder="Character Name"
           />
           <button onClick={handleExport} className="flex items-center gap-2 bg-indigo-600 hover:bg-indigo-500 px-3 py-1.5 rounded text-xs font-medium transition-colors">
             <Download size={14} /> Export .tscn
           </button>
        </div>
      </header>

      {/* Main Content */}
      <div className="flex-1 flex overflow-hidden">
        
        {/* Left Sidebar: Animations & Images */}
        <aside className="w-64 bg-zinc-900 border-r border-zinc-800 flex flex-col shrink-0">
          
          {/* Animation List */}
          <div className="flex-1 flex flex-col min-h-0 border-b border-zinc-800">
            <div className="p-2 bg-zinc-950/50 flex justify-between items-center">
                <span className="text-xs font-semibold text-zinc-400">ANIMATIONS</span>
                <button 
                  onClick={() => {
                    const id = crypto.randomUUID();
                    setProject(p => ({
                        ...p,
                        animations: [...p.animations, { id, name: 'NEW_ANIM', isLooping: false, frames: [] }]
                    }));
                    setActiveAnimId(id);
                    setActiveFrameIndex(0);
                  }}
                  className="p-1 hover:bg-zinc-800 rounded"
                >
                    <PlusIcon />
                </button>
            </div>
            <div className="overflow-y-auto flex-1 p-2 space-y-1">
                {project.animations.map(anim => (
                    <div 
                        key={anim.id}
                        onClick={() => { setActiveAnimId(anim.id); setActiveFrameIndex(0); }}
                        className={`px-3 py-2 text-sm rounded cursor-pointer flex justify-between items-center group ${activeAnimId === anim.id ? 'bg-indigo-900/50 text-indigo-100 border border-indigo-500/30' : 'hover:bg-zinc-800 text-zinc-400'}`}
                    >
                        <span>{anim.name}</span>
                        <div className="text-[10px] text-zinc-600 font-mono">{anim.frames.length}F</div>
                    </div>
                ))}
            </div>
          </div>

          {/* Project Images */}
          <div className="h-1/3 flex flex-col min-h-0 bg-zinc-900">
             <div className="p-2 bg-zinc-950/50 flex justify-between items-center border-t border-zinc-800">
                <span className="text-xs font-semibold text-zinc-400">SPRITES</span>
                <label className="p-1 hover:bg-zinc-800 rounded cursor-pointer" title="Upload Images">
                    <Upload size={14} />
                    <input type="file" multiple accept="image/*" className="hidden" onChange={handleImageUpload} />
                </label>
             </div>
             <div className="overflow-y-auto flex-1 p-2 grid grid-cols-3 gap-2 content-start">
                {Object.values(project.images).map((img: UploadedImage) => (
                    <div 
                        key={img.id}
                        title={img.name}
                        onClick={() => assignImageToFrame(img.id)}
                        className={`aspect-square bg-zinc-950 border border-zinc-800 rounded flex items-center justify-center overflow-hidden cursor-pointer hover:border-zinc-500 ${activeFrame?.imageId === img.id ? 'ring-1 ring-emerald-500' : ''}`}
                    >
                        <img src={img.url} className="max-w-full max-h-full object-contain pixelated" />
                    </div>
                ))}
                {Object.keys(project.images).length === 0 && (
                    <div className="col-span-3 text-center py-4 text-xs text-zinc-600">
                        Upload sprites to begin
                    </div>
                )}
             </div>
          </div>
        </aside>

        {/* Center: Viewport & Timeline */}
        <main className="flex-1 flex flex-col min-w-0 bg-zinc-800/50">
            {/* Toolbar */}
            <div className="h-10 border-b border-zinc-700 bg-zinc-800 flex items-center px-4 gap-4 justify-between">
                <div className="flex items-center bg-zinc-900 rounded-md p-0.5 border border-zinc-700">
                    <ToolBtn active={tool==='select'} onClick={() => setTool('select')} icon={<MousePointer2 size={16} />} label="Select" />
                    <ToolBtn active={tool==='move_offset'} onClick={() => setTool('move_offset')} icon={<Crosshair size={16} />} label="Set Offset" />
                    <div className="w-px h-4 bg-zinc-700 mx-1"></div>
                    <ToolBtn active={tool==='draw_body'} onClick={() => setTool('draw_body')} icon={<Square size={16} color="#4ade80" />} label="Body Box" />
                    <ToolBtn active={tool==='draw_attack'} onClick={() => setTool('draw_attack')} icon={<Square size={16} color="#f87171" />} label="Hit Box" />
                </div>

                <div className="flex items-center gap-2">
                    <span className="text-xs text-zinc-400">Zoom:</span>
                    <select 
                        className="bg-zinc-900 border border-zinc-700 text-xs rounded px-1 py-0.5"
                        value={zoomIndex}
                        onChange={(e) => setZoomIndex(Number(e.target.value))}
                    >
                        {ZOOM_LEVELS.map((z, i) => <option key={z} value={i}>{z}x</option>)}
                    </select>
                </div>
            </div>

            <Viewport 
                frame={activeFrame}
                image={activeImage}
                tool={tool}
                zoom={ZOOM_LEVELS[zoomIndex]}
                onUpdateFrame={updateFrame}
            />

            <Timeline 
                frames={activeAnim?.frames || []}
                images={project.images}
                selectedFrameIndex={activeFrameIndex}
                onSelectFrame={setActiveFrameIndex}
                onAddFrame={addFrame}
                onRemoveFrame={(idx) => {
                    if(!activeAnim) return;
                    const newFrames = activeAnim.frames.filter((_, i) => i !== idx);
                    updateAnimation(activeAnim.id, { ...activeAnim, frames: newFrames });
                    setActiveFrameIndex(Math.max(0, idx - 1));
                }}
                onDuplicateFrame={(idx) => {
                    if(!activeAnim) return;
                    const frameToCopy = activeAnim.frames[idx];
                    const newFrame = { ...frameToCopy, id: crypto.randomUUID(), boxes: frameToCopy.boxes.map(b => ({...b, id: crypto.randomUUID()})) };
                    const newFrames = [...activeAnim.frames];
                    newFrames.splice(idx + 1, 0, newFrame);
                    updateAnimation(activeAnim.id, { ...activeAnim, frames: newFrames });
                    setActiveFrameIndex(idx + 1);
                }}
            />
        </main>

        {/* Right Sidebar: Properties */}
        <aside className="w-64 bg-zinc-900 border-l border-zinc-800 p-4 overflow-y-auto shrink-0">
            {activeAnim && (
                <div className="mb-6">
                    <h3 className="text-xs font-bold text-zinc-500 uppercase mb-3">Animation Settings</h3>
                    <div className="space-y-3">
                        <div>
                            <label className="block text-xs text-zinc-400 mb-1">Name</label>
                            <input 
                                className="w-full bg-zinc-800 border border-zinc-700 rounded px-2 py-1 text-sm uppercase"
                                value={activeAnim.name}
                                onChange={(e) => updateAnimation(activeAnim.id, {...activeAnim, name: e.target.value})}
                                placeholder="IDLE, WALK..."
                            />
                        </div>
                        <div className="flex items-center gap-2">
                            <input 
                                type="checkbox"
                                checked={activeAnim.isLooping}
                                onChange={(e) => updateAnimation(activeAnim.id, {...activeAnim, isLooping: e.target.checked})}
                                id="loopCheck"
                            />
                            <label htmlFor="loopCheck" className="text-sm text-zinc-300">Loop Animation</label>
                        </div>
                    </div>
                </div>
            )}

            {activeFrame && (
                <div>
                    <h3 className="text-xs font-bold text-zinc-500 uppercase mb-3 border-t border-zinc-800 pt-3">Frame {activeFrameIndex + 1} Properties</h3>
                    <div className="space-y-3">
                        <div>
                            <label className="block text-xs text-zinc-400 mb-1">Duration (sec)</label>
                            <input 
                                type="number" step="0.01"
                                className="w-full bg-zinc-800 border border-zinc-700 rounded px-2 py-1 text-sm"
                                value={activeFrame.duration}
                                onChange={(e) => updateFrame({...activeFrame, duration: parseFloat(e.target.value)})}
                            />
                        </div>
                        <div className="grid grid-cols-2 gap-2">
                            <div>
                                <label className="block text-xs text-zinc-400 mb-1">Offset X</label>
                                <input 
                                    type="number"
                                    className="w-full bg-zinc-800 border border-zinc-700 rounded px-2 py-1 text-sm"
                                    value={activeFrame.offset.x}
                                    onChange={(e) => updateFrame({...activeFrame, offset: { ...activeFrame.offset, x: parseInt(e.target.value)}})}
                                />
                            </div>
                            <div>
                                <label className="block text-xs text-zinc-400 mb-1">Offset Y</label>
                                <input 
                                    type="number"
                                    className="w-full bg-zinc-800 border border-zinc-700 rounded px-2 py-1 text-sm"
                                    value={activeFrame.offset.y}
                                    onChange={(e) => updateFrame({...activeFrame, offset: { ...activeFrame.offset, y: parseInt(e.target.value)}})}
                                />
                            </div>
                        </div>

                        <div className="pt-2">
                            <div className="text-xs text-zinc-500 mb-2 flex justify-between">
                                <span>COLLISION BOXES</span>
                                <span>{activeFrame.boxes.length}</span>
                            </div>
                            <div className="space-y-1 max-h-40 overflow-y-auto">
                                {activeFrame.boxes.map((box, i) => (
                                    <div key={box.id} className={`flex items-center justify-between px-2 py-1 rounded text-xs ${box.type === 'body' ? 'bg-green-900/30 text-green-200' : 'bg-red-900/30 text-red-200'}`}>
                                        <span>{box.type === 'body' ? 'Body' : 'Attack'} ({Math.round(box.w)}x{Math.round(box.h)})</span>
                                        <button 
                                            onClick={() => updateFrame({...activeFrame, boxes: activeFrame.boxes.filter(b => b.id !== box.id)})}
                                            className="text-zinc-500 hover:text-white"
                                        >×</button>
                                    </div>
                                ))}
                            </div>
                        </div>
                    </div>
                </div>
            )}

            {!activeFrame && (
                <div className="text-zinc-600 text-xs italic mt-10 text-center">
                    Select a frame to edit properties.
                </div>
            )}
        </aside>

      </div>
    </div>
  );
};

// --- Sub Components ---

const ToolBtn = ({ active, onClick, icon, label }: { active: boolean, onClick: () => void, icon: React.ReactNode, label: string }) => (
    <button
        onClick={onClick}
        title={label}
        className={`p-1.5 rounded-md transition-all ${active ? 'bg-indigo-600 text-white shadow-sm' : 'text-zinc-400 hover:text-zinc-100 hover:bg-zinc-700'}`}
    >
        {icon}
    </button>
);

const PlusIcon = () => (
    <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round"><path d="M5 12h14"/><path d="M12 5v14"/></svg>
);

export default App;
