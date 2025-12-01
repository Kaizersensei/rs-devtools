import React, { useRef, useEffect, useState, MouseEvent } from 'react';
import { Frame, UploadedImage, EditorTool, Rect, CollisionBox } from '../types';
import { COLORS } from '../constants';
import { Crosshair, Move, MousePointer2 } from 'lucide-react';

interface ViewportProps {
  frame: Frame | undefined;
  image: UploadedImage | undefined;
  tool: EditorTool;
  zoom: number;
  onUpdateFrame: (updated: Frame) => void;
}

const Viewport: React.FC<ViewportProps> = ({ frame, image, tool, zoom, onUpdateFrame }) => {
  const canvasRef = useRef<HTMLCanvasElement>(null);
  const [dragStart, setDragStart] = useState<{ x: number; y: number } | null>(null);
  const [activeBoxId, setActiveBoxId] = useState<string | null>(null);
  const [panning, setPanning] = useState(false);
  const [panOffset, setPanOffset] = useState({ x: 0, y: 0 });

  // Render Loop
  useEffect(() => {
    const canvas = canvasRef.current;
    if (!canvas) return;
    const ctx = canvas.getContext('2d');
    if (!ctx) return;

    // Reset
    ctx.clearRect(0, 0, canvas.width, canvas.height);
    ctx.imageSmoothingEnabled = false; // Pixel art mode

    // Draw Grid (Virtual Center)
    const centerX = canvas.width / 2 + panOffset.x;
    const centerY = canvas.height / 2 + panOffset.y;
    
    ctx.beginPath();
    ctx.strokeStyle = '#333';
    ctx.lineWidth = 1;
    ctx.moveTo(centerX, 0);
    ctx.lineTo(centerX, canvas.height);
    ctx.moveTo(0, centerY);
    ctx.lineTo(canvas.width, centerY);
    ctx.stroke();

    if (image && frame) {
      const imgEl = new Image();
      imgEl.src = image.url;
      
      // Draw Image
      // OpenBOR logic: Offset is the "Pivot" relative to the image top-left.
      // We place the pivot at the canvas center (centerX, centerY).
      // So Image X = CenterX - OffsetX * Zoom
      const drawX = centerX - (frame.offset.x * zoom);
      const drawY = centerY - (frame.offset.y * zoom);
      const drawW = image.width * zoom;
      const drawH = image.height * zoom;

      // We need to wait for image load in a real app, but blob URLs are usually fast.
      // For this simplified React render cycle, we assume cached or quick load.
      // In a robust app, we'd preload images. Here we try direct draw.
      ctx.drawImage(imgEl, drawX, drawY, drawW, drawH);

      // Draw Boxes
      frame.boxes.forEach(box => {
        const bx = drawX + (box.x * zoom);
        const by = drawY + (box.y * zoom);
        const bw = box.w * zoom;
        const bh = box.h * zoom;

        ctx.fillStyle = box.type === 'body' ? COLORS.body : COLORS.attack;
        ctx.strokeStyle = box.type === 'body' ? COLORS.bodyBorder : COLORS.attackBorder;
        ctx.lineWidth = 2;
        
        ctx.fillRect(bx, by, bw, bh);
        ctx.strokeRect(bx, by, bw, bh);

        // Highlight selection
        if (box.id === activeBoxId) {
            ctx.strokeStyle = '#fff';
            ctx.setLineDash([4, 4]);
            ctx.strokeRect(bx, by, bw, bh);
            ctx.setLineDash([]);
        }
      });

      // Draw Pivot Point (Offset)
      ctx.strokeStyle = COLORS.offset;
      ctx.lineWidth = 2;
      ctx.beginPath();
      const crossSize = 10;
      ctx.moveTo(centerX - crossSize, centerY);
      ctx.lineTo(centerX + crossSize, centerY);
      ctx.moveTo(centerX, centerY - crossSize);
      ctx.lineTo(centerX, centerY + crossSize);
      ctx.stroke();

      // Label
      ctx.fillStyle = COLORS.offset;
      ctx.font = '12px monospace';
      ctx.fillText(`Offset (${frame.offset.x}, ${frame.offset.y})`, centerX + 5, centerY - 5);
    }

  }, [frame, image, zoom, panOffset, activeBoxId, frame?.boxes, frame?.offset]);

  // Mouse Handlers
  const handleMouseDown = (e: MouseEvent) => {
    if (!frame) return;

    const canvas = canvasRef.current;
    if(!canvas) return;
    const rect = canvas.getBoundingClientRect();
    const mx = e.clientX - rect.left;
    const my = e.clientY - rect.top;

    // Helper: Screen to Sprite Local Coords
    const centerX = canvas.width / 2 + panOffset.x;
    const centerY = canvas.height / 2 + panOffset.y;
    // Sprite Origin on Screen
    const originX = centerX - (frame.offset.x * zoom);
    const originY = centerY - (frame.offset.y * zoom);

    const localX = Math.floor((mx - originX) / zoom);
    const localY = Math.floor((my - originY) / zoom);

    // Pan (Middle click or Space+Click logic simulated via specific tool check if needed, strictly middle click here)
    if (e.button === 1) {
        setPanning(true);
        setDragStart({ x: mx, y: my });
        return;
    }

    if (tool === 'select') {
        // Find clicked box
        // Reverse iterate to find top-most
        const clickedBox = [...frame.boxes].reverse().find(b => {
             return localX >= b.x && localX <= b.x + b.w && localY >= b.y && localY <= b.y + b.h;
        });
        setActiveBoxId(clickedBox ? clickedBox.id : null);
        if (clickedBox) {
             setDragStart({ x: mx, y: my }); // Prepare for move
        }
    } else if (tool === 'move_offset') {
        // Dragging the image relative to center (changing offset)
        setDragStart({ x: mx, y: my });
    } else if (tool === 'draw_body' || tool === 'draw_attack') {
        // Start drawing box
        setDragStart({ x: localX, y: localY }); // Store LOCAL start coords
    }
  };

  const handleMouseMove = (e: MouseEvent) => {
    if (!dragStart || !frame) return;
    const canvas = canvasRef.current;
    if(!canvas) return;
    const rect = canvas.getBoundingClientRect();
    const mx = e.clientX - rect.left;
    const my = e.clientY - rect.top;

    if (panning) {
        const dx = mx - dragStart.x;
        const dy = my - dragStart.y;
        setPanOffset(prev => ({ x: prev.x + dx, y: prev.y + dy }));
        setDragStart({ x: mx, y: my });
        return;
    }

    if (tool === 'move_offset') {
        // Calculate delta in sprite pixels
        const dx = (mx - dragStart.x) / zoom;
        const dy = (my - dragStart.y) / zoom;
        // Inverse logic: Moving mouse right moves pivot left relative to image (or image moves right)
        // Standard OpenBOR: Offset is coordinates of the pivot inside the image.
        // Visually: We are dragging the image. If image moves right, Pivot (Offset) X decreases.
        const newOffset = {
            x: Math.round(frame.offset.x - dx),
            y: Math.round(frame.offset.y - dy)
        };
        onUpdateFrame({ ...frame, offset: newOffset });
        setDragStart({ x: mx, y: my }); // Reset drag start to current
    } else if (tool === 'select' && activeBoxId) {
        // Moving a box
        const dx = (mx - dragStart.x) / zoom;
        const dy = (my - dragStart.y) / zoom;
        
        const updatedBoxes = frame.boxes.map(b => {
            if (b.id === activeBoxId) {
                return { ...b, x: b.x + dx, y: b.y + dy };
            }
            return b;
        });
        
        // Defer update slightly or handle locally for performance, but straightforward here
        onUpdateFrame({ ...frame, boxes: updatedBoxes });
        setDragStart({ x: mx, y: my });
    }
    // Drawing visual feedback is handled in render, but we need temporary state for drawing rects
    // For simplicity in this single file component, we'll implement 'drag to create' on mouse up
  };

  const handleMouseUp = (e: MouseEvent) => {
    if (panning) {
        setPanning(false);
        setDragStart(null);
        return;
    }

    if (!dragStart || !frame) return;

    if (tool === 'draw_body' || tool === 'draw_attack') {
        const canvas = canvasRef.current;
        if(!canvas) return;
        const rect = canvas.getBoundingClientRect();
        
        const centerX = canvas.width / 2 + panOffset.x;
        const centerY = canvas.height / 2 + panOffset.y;
        const originX = centerX - (frame.offset.x * zoom);
        const originY = centerY - (frame.offset.y * zoom);

        const mx = e.clientX - rect.left;
        const my = e.clientY - rect.top;
        
        const endLocalX = Math.floor((mx - originX) / zoom);
        const endLocalY = Math.floor((my - originY) / zoom);

        const startLocalX = dragStart.x; // stored as local in mousedown
        const startLocalY = dragStart.y;

        const x = Math.min(startLocalX, endLocalX);
        const y = Math.min(startLocalY, endLocalY);
        const w = Math.abs(endLocalX - startLocalX);
        const h = Math.abs(endLocalY - startLocalY);

        if (w > 2 && h > 2) {
            const newBox: CollisionBox = {
                id: crypto.randomUUID(),
                type: tool === 'draw_body' ? 'body' : 'attack',
                x, y, w, h
            };
            onUpdateFrame({ ...frame, boxes: [...frame.boxes, newBox] });
        }
    }
    setDragStart(null);
  };

  const deleteActiveBox = () => {
    if(activeBoxId && frame) {
        onUpdateFrame({
            ...frame,
            boxes: frame.boxes.filter(b => b.id !== activeBoxId)
        });
        setActiveBoxId(null);
    }
  }

  // Keyboard listener for delete
  useEffect(() => {
    const handleKey = (e: KeyboardEvent) => {
        if (e.key === 'Delete' || e.key === 'Backspace') {
            deleteActiveBox();
        }
    }
    window.addEventListener('keydown', handleKey);
    return () => window.removeEventListener('keydown', handleKey);
  }, [activeBoxId, frame]);


  return (
    <div className="relative flex-1 bg-zinc-900 overflow-hidden cursor-crosshair">
      <div className="absolute top-4 left-4 flex gap-2 bg-zinc-800 p-2 rounded border border-zinc-700 pointer-events-none">
         <span className="text-xs text-zinc-400">Controls: Left Click to Draw/Select, Middle Click to Pan, Del to remove box</span>
      </div>
      <canvas
        ref={canvasRef}
        width={1200}
        height={800} // In real app, resize observer
        className="w-full h-full block"
        onMouseDown={handleMouseDown}
        onMouseMove={handleMouseMove}
        onMouseUp={handleMouseUp}
        onMouseLeave={() => setDragStart(null)}
        onContextMenu={(e) => e.preventDefault()}
      />
    </div>
  );
};

export default Viewport;
