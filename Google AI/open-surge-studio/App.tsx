import React, { useState } from 'react';
import { SpriteEditor } from './components/SpriteEditor';
import { BricksetEditor } from './components/BricksetEditor';
import { BackgroundEditor } from './components/BackgroundEditor';
import { Layers, Image as ImageIcon, Grid, Gamepad2 } from 'lucide-react';

enum Tool {
  SPRITE = 'sprite',
  BRICKSET = 'brickset',
  BACKGROUND = 'background'
}

const App: React.FC = () => {
  const [activeTool, setActiveTool] = useState<Tool>(Tool.SPRITE);

  return (
    <div className="flex h-screen bg-slate-950 text-slate-100 font-sans selection:bg-surge-600 selection:text-white">
      {/* Sidebar Navigation */}
      <div className="w-20 flex flex-col items-center py-6 bg-slate-900 border-r border-slate-800 z-50">
        <div className="mb-8 p-2 bg-gradient-to-br from-surge-600 to-surge-800 rounded-lg shadow-lg shadow-surge-600/20">
          <Gamepad2 size={28} className="text-white" />
        </div>
        
        <nav className="flex flex-col gap-4 w-full px-2">
          <NavButton 
            active={activeTool === Tool.SPRITE} 
            onClick={() => setActiveTool(Tool.SPRITE)} 
            icon={<ImageIcon size={20} />} 
            label="Sprites" 
          />
          <NavButton 
            active={activeTool === Tool.BRICKSET} 
            onClick={() => setActiveTool(Tool.BRICKSET)} 
            icon={<Grid size={20} />} 
            label="Bricks" 
          />
          <NavButton 
            active={activeTool === Tool.BACKGROUND} 
            onClick={() => setActiveTool(Tool.BACKGROUND)} 
            icon={<Layers size={20} />} 
            label="Backgrnds" 
          />
        </nav>
        
        <div className="mt-auto text-[10px] text-slate-600 text-center px-2">
            v1.0.0<br/>Open Surge
        </div>
      </div>

      {/* Main Content Area */}
      <main className="flex-1 overflow-hidden relative">
        {activeTool === Tool.SPRITE && <SpriteEditor />}
        {activeTool === Tool.BRICKSET && <BricksetEditor />}
        {activeTool === Tool.BACKGROUND && <BackgroundEditor />}
      </main>
    </div>
  );
};

const NavButton: React.FC<{ active: boolean; onClick: () => void; icon: React.ReactNode; label: string }> = ({ active, onClick, icon, label }) => (
  <button
    onClick={onClick}
    className={`flex flex-col items-center justify-center p-3 rounded-lg transition-all duration-200 group w-full ${
      active 
        ? 'bg-slate-800 text-surge-500 shadow-inner' 
        : 'text-slate-400 hover:bg-slate-800 hover:text-slate-200'
    }`}
  >
    <div className={`mb-1 ${active ? 'scale-110' : 'scale-100'} transition-transform`}>{icon}</div>
    <span className="text-[10px] font-medium tracking-wide">{label}</span>
  </button>
);

export default App;
