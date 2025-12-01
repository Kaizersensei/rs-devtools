import React from 'react';
import { Frame, UploadedImage } from '../types';
import { Plus, Trash2, Copy } from 'lucide-react';

interface TimelineProps {
  frames: Frame[];
  images: Record<string, UploadedImage>;
  selectedFrameIndex: number;
  onSelectFrame: (index: number) => void;
  onAddFrame: () => void;
  onRemoveFrame: (index: number) => void;
  onDuplicateFrame: (index: number) => void;
}

const Timeline: React.FC<TimelineProps> = ({
  frames,
  images,
  selectedFrameIndex,
  onSelectFrame,
  onAddFrame,
  onRemoveFrame,
  onDuplicateFrame
}) => {
  return (
    <div className="h-32 bg-zinc-900 border-t border-zinc-800 flex flex-col">
      <div className="h-8 bg-zinc-950 flex items-center px-4 justify-between">
        <span className="text-xs font-bold text-zinc-400 uppercase tracking-wider">Timeline</span>
        <button
            onClick={onAddFrame}
            className="flex items-center gap-1 text-xs bg-emerald-700 hover:bg-emerald-600 px-2 py-1 rounded text-white"
        >
            <Plus size={12} /> Add Frame
        </button>
      </div>
      <div className="flex-1 overflow-x-auto p-2 flex gap-2">
        {frames.map((frame, idx) => {
            const img = images[frame.imageId];
            return (
                <div
                    key={frame.id}
                    onClick={() => onSelectFrame(idx)}
                    className={`
                        relative group flex-shrink-0 w-24 h-full bg-zinc-800 border-2 rounded cursor-pointer overflow-hidden
                        ${idx === selectedFrameIndex ? 'border-indigo-500' : 'border-zinc-700 hover:border-zinc-600'}
                    `}
                >
                    <div className="absolute top-1 left-1 bg-black/50 text-[10px] px-1 rounded text-white z-10">
                        {idx + 1}
                    </div>
                    {img ? (
                        <div className="w-full h-full flex items-center justify-center p-1">
                            <img src={img.url} className="max-w-full max-h-full object-contain pixelated" alt="frame" />
                        </div>
                    ) : (
                        <div className="w-full h-full flex items-center justify-center text-zinc-600 text-xs">
                            No Img
                        </div>
                    )}
                    
                    <div className="absolute bottom-1 right-1 flex gap-1 opacity-0 group-hover:opacity-100 transition-opacity">
                         <button 
                            onClick={(e) => { e.stopPropagation(); onDuplicateFrame(idx); }}
                            className="p-1 bg-zinc-700 hover:bg-zinc-600 rounded text-zinc-200"
                            title="Duplicate"
                         >
                            <Copy size={10} />
                         </button>
                         <button 
                            onClick={(e) => { e.stopPropagation(); onRemoveFrame(idx); }}
                            className="p-1 bg-red-900 hover:bg-red-800 rounded text-red-200"
                            title="Delete"
                         >
                            <Trash2 size={10} />
                         </button>
                    </div>
                </div>
            );
        })}
        {frames.length === 0 && (
            <div className="flex items-center justify-center text-zinc-500 text-sm w-full">
                No frames in this animation. Add one to start.
            </div>
        )}
      </div>
    </div>
  );
};

export default Timeline;
