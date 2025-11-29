import React, { useState } from 'react';
import type { ParsedC2Project, C2EventSheet, C2Event, C2ObjectType, C2Folder, C2ProjectFile } from '../types';
import { Icon } from './Icon';

interface ProjectViewerProps {
    project: ParsedC2Project;
    fileName: string;
    onReset: () => void;
}

type View = 'structure' | 'events' | 'variables' | 'plugins';

const TabButton: React.FC<{ active: boolean; onClick: () => void; icon: React.ReactNode; children: React.ReactNode }> = ({ active, onClick, icon, children }) => (
    <button
        onClick={onClick}
        className={`flex items-center gap-2 px-4 py-2 text-sm font-semibold rounded-md transition-colors duration-200 ${
            active ? 'bg-cyan-500 text-slate-900' : 'text-slate-300 hover:bg-slate-700'
        }`}
    >
        {icon}
        {children}
    </button>
);

const EventView: React.FC<{ event: C2Event; level?: number }> = ({ event, level = 0 }) => {
    const getEventColor = (type: C2Event['type']) => {
        switch (type) {
            case 'event': return 'border-l-blue-500';
            case 'comment': return 'border-l-slate-500 text-slate-400 italic';
            case 'group': return 'border-l-purple-500 font-semibold';
            default: return 'border-l-slate-700';
        }
    };
    
    if (event.type === 'empty') return null;

    return (
        <div style={{ marginLeft: `${level * 20}px` }} className={`mt-2 first:mt-0 ${event.disabled ? 'opacity-50' : ''}`}>
            <div className={`pl-3 border-l-2 ${getEventColor(event.type)}`}>
                {event.text && <p className="mb-1">{event.text}</p>}
                <div className="font-mono text-sm">
                    {event.conditions.map((cond, i) => (
                        <div key={i} className="flex items-start">
                            <span className={`mr-2 ${cond.inverted ? 'text-red-400' : 'text-cyan-400'}`}>{cond.inverted ? 'X' : '+'}</span>
                            <p className="text-slate-300" dangerouslySetInnerHTML={{ __html: cond.text }} />
                        </div>
                    ))}
                    {event.actions.map((act, i) => (
                        <div key={i} className="flex items-start">
                            <span className="mr-2 text-green-400">{'->'}</span>
                            <p className="text-slate-300" dangerouslySetInnerHTML={{ __html: act.text }} />
                        </div>
                    ))}
                </div>
            </div>
            {event.subEvents && event.subEvents.length > 0 && (
                <div className="mt-2">
                    {event.subEvents.map((subEvent, i) => (
                        <EventView key={i} event={subEvent} level={level + 1} />
                    ))}
                </div>
            )}
        </div>
    );
};


const EventSheetView: React.FC<{ eventSheets: C2EventSheet[] }> = ({ eventSheets }) => {
    const [selectedSheet, setSelectedSheet] = useState<C2EventSheet | null>(eventSheets[0] || null);
    
    if (!selectedSheet) {
        return <div className="p-4 text-center text-slate-400">No event sheets found in this project.</div>
    }

    return (
        <div className="flex flex-col h-full">
            <div className="flex-shrink-0 p-4 bg-slate-800/50 rounded-t-lg border-b border-slate-700">
                <label htmlFor="event-sheet-select" className="text-sm font-medium text-slate-400 mr-2">Select Event Sheet:</label>
                <select
                    id="event-sheet-select"
                    value={selectedSheet.name}
                    onChange={(e) => setSelectedSheet(eventSheets.find(s => s.name === e.target.value) || null)}
                    className="bg-slate-700 border border-slate-600 rounded-md px-3 py-1 text-slate-200 focus:ring-cyan-500 focus:border-cyan-500"
                >
                    {eventSheets.map(sheet => <option key={sheet.name} value={sheet.name}>{sheet.name}</option>)}
                </select>
            </div>
            <div className="flex-grow overflow-y-auto p-4">
                {selectedSheet.events.map((event, i) => <EventView key={i} event={event} />)}
            </div>
        </div>
    );
};

const AccordionItem: React.FC<{ title: string; children: React.ReactNode }> = ({ title, children }) => {
    const [isOpen, setIsOpen] = useState(false);
    return (
        <div className="border-b border-slate-700">
            <button onClick={() => setIsOpen(!isOpen)} className="w-full flex justify-between items-center p-4 text-left hover:bg-slate-800/50 transition-colors">
                <span className="font-semibold text-lg text-slate-200">{title}</span>
                <Icon name={isOpen ? 'chevron-down' : 'chevron-right'} className="w-5 h-5 text-slate-400" />
            </button>
            {isOpen && <div className="p-4 bg-slate-900">{children}</div>}
        </div>
    );
};

const VariableView: React.FC<{ objectTypes: C2ObjectType[] }> = ({ objectTypes }) => {
    const objectsWithVars = objectTypes.filter(obj => obj.variables.length > 0);
    if(objectsWithVars.length === 0) {
        return <div className="p-4 text-center text-slate-400">No objects with variables found.</div>
    }
    return (
        <div className="overflow-y-auto h-full">
            {objectsWithVars.map(obj => (
                <AccordionItem key={obj.name} title={obj.name}>
                    <table className="w-full text-left text-sm">
                        <thead className="bg-slate-800">
                            <tr>
                                <th className="p-2">Variable</th>
                                <th className="p-2">Type</th>
                                <th className="p-2">Description</th>
                                <th className="p-2">References</th>
                            </tr>
                        </thead>
                        <tbody className="divide-y divide-slate-700">
                            {obj.variables.map(variable => (
                                <tr key={variable.name}>
                                    <td className="p-2 font-mono text-cyan-300">{variable.name}</td>
                                    <td className="p-2 font-mono text-purple-300">{variable.type}</td>
                                    <td className="p-2 text-slate-400 italic">{variable.description || 'N/A'}</td>
                                    <td className="p-2">
                                        {variable.references.length > 0 ? (
                                             <ul className="list-disc list-inside max-h-32 overflow-y-auto">
                                                {variable.references.map((ref, i) => (
                                                    <li key={i} className="truncate" title={`${ref.sheet}: ${ref.eventText}`}>
                                                        <span className="font-semibold">{ref.sheet}:</span> {ref.eventText}
                                                    </li>
                                                ))}
                                            </ul>
                                        ) : <span className="text-slate-500">None</span>}
                                    </td>
                                </tr>
                            ))}
                        </tbody>
                    </table>
                </AccordionItem>
            ))}
        </div>
    );
};

const PluginView: React.FC<{ objectTypes: C2ObjectType[] }> = ({ objectTypes }) => {
    const objectsWithPlugins = objectTypes.filter(obj => obj.plugins.length > 0 || obj.effects.length > 0);
    if(objectsWithPlugins.length === 0) {
        return <div className="p-4 text-center text-slate-400">No objects with plugins or effects found.</div>
    }
    return (
        <div className="overflow-y-auto h-full">
            {objectsWithPlugins.map(obj => (
                <AccordionItem key={obj.name} title={obj.name}>
                    <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
                        <div>
                            <h4 className="font-semibold text-slate-300 mb-2">Plugins & Behaviors</h4>
                            {obj.plugins.length > 0 ? (
                                <ul className="list-disc list-inside space-y-1">
                                    {obj.plugins.map(p => <li key={p.id} className="font-mono text-cyan-300">{p.name} <span className="text-slate-500 text-xs">({p.id})</span></li>)}
                                </ul>
                            ) : <p className="text-slate-500">None</p>}
                        </div>
                        <div>
                            <h4 className="font-semibold text-slate-300 mb-2">Effects / Shaders</h4>
                            {obj.effects.length > 0 ? (
                                <ul className="list-disc list-inside space-y-1">
                                    {obj.effects.map(e => <li key={e.id} className="font-mono text-purple-300">{e.name}</li>)}
                                </ul>
                            ) : <p className="text-slate-500">None</p>}
                        </div>
                    </div>
                </AccordionItem>
            ))}
        </div>
    );
};

const ProjectStructureView: React.FC<{ objectTypes: C2ObjectType[]; folderStructure: C2Folder[] }> = ({ objectTypes, folderStructure }) => {
    
    const FileIcon: React.FC<{type: C2ProjectFile['type']}> = ({type}) => {
        switch(type) {
            case 'object': return <Icon name="cube" className="w-4 h-4 text-cyan-400" />;
            case 'layout': return <Icon name="layout" className="w-4 h-4 text-purple-400" />;
            case 'eventsheet': return <Icon name="code" className="w-4 h-4 text-green-400" />;
            default: return <Icon name="file" className="w-4 h-4 text-slate-500" />;
        }
    };
    
    const FolderTree: React.FC<{ folder: C2Folder; level?: number }> = ({ folder, level = 0 }) => {
        const [isOpen, setIsOpen] = useState(true);
        return (
            <div style={{ paddingLeft: `${level * 12}px` }}>
                <button onClick={() => setIsOpen(!isOpen)} className="flex items-center gap-2 py-1 hover:bg-slate-700/50 w-full text-left rounded px-1">
                    <Icon name={isOpen ? 'chevron-down' : 'chevron-right'} className="w-4 h-4 flex-shrink-0" />
                    <Icon name="folder" className="w-5 h-5 text-amber-400" />
                    <span className="font-semibold">{folder.name}</span>
                </button>
                {isOpen && (
                    <div className="pl-4 border-l-2 border-slate-700 ml-2.5">
                         {folder.subfolders.map(subfolder => <FolderTree key={subfolder.name} folder={subfolder} level={0} />)}
                         {folder.files.map(file => (
                             <div key={file.name} className="flex items-center gap-2 py-1 pl-2">
                                <FileIcon type={file.type} />
                                <span>{file.name}</span>
                             </div>
                         ))}
                    </div>
                )}
            </div>
        )
    };
    
    return (
        <div className="grid md:grid-cols-3 h-full overflow-hidden">
            <div className="md:col-span-1 md:border-r border-slate-700 p-4 overflow-y-auto">
                <h3 className="text-xl font-bold mb-3 text-slate-200">All Object Types</h3>
                <ul className="space-y-1">
                    {objectTypes.map(obj => (
                        <li key={obj.name} className="flex items-center gap-2 text-slate-300 p-1 rounded hover:bg-slate-700/50">
                           <Icon name="cube" className="w-4 h-4 text-cyan-400 flex-shrink-0"/> <span>{obj.name}</span>
                        </li>
                    ))}
                </ul>
            </div>
            <div className="md:col-span-2 p-4 overflow-y-auto">
                <h3 className="text-xl font-bold mb-3 text-slate-200">Project Folder Structure</h3>
                <div className="space-y-1">
                    {folderStructure.map(folder => <FolderTree key={folder.name} folder={folder} />)}
                </div>
            </div>
        </div>
    );
};


export const ProjectViewer: React.FC<ProjectViewerProps> = ({ project, fileName, onReset }) => {
    const [activeView, setActiveView] = useState<View>('structure');
    
    const renderView = () => {
        switch (activeView) {
            case 'structure':
                return <ProjectStructureView objectTypes={project.objectTypes} folderStructure={project.folderStructure} />;
            case 'events':
                return <EventSheetView eventSheets={project.eventSheets} />;
            case 'variables':
                return <VariableView objectTypes={project.objectTypes} />;
            case 'plugins':
                return <PluginView objectTypes={project.objectTypes} />;
            default:
                return null;
        }
    };
    
    return (
        <div className="flex flex-col h-full w-full bg-slate-800 rounded-xl border border-slate-700 shadow-2xl">
            <header className="flex-shrink-0 flex items-center justify-between p-4 border-b border-slate-700">
                <div className="flex items-center gap-3">
                    <Icon name="file" className="w-6 h-6 text-cyan-400" />
                    <div>
                        <h2 className="font-bold text-xl text-slate-100">{project.projectName}</h2>
                        <p className="text-sm text-slate-400">{fileName}</p>
                    </div>
                </div>
                 <button
                    onClick={onReset}
                    title="Load another project"
                    className="bg-slate-700 hover:bg-slate-600 text-slate-300 font-bold p-2 rounded-md transition-colors duration-200"
                >
                    <Icon name="reset" className="w-5 h-5" />
                </button>
            </header>
            
            <div className="flex-shrink-0 p-2 border-b border-slate-700 bg-slate-900/50">
                 <div className="flex items-center gap-2">
                    <TabButton active={activeView === 'structure'} onClick={() => setActiveView('structure')} icon={<Icon name="structure" className="w-4 h-4" />}>
                        Project Structure
                    </TabButton>
                    <TabButton active={activeView === 'events'} onClick={() => setActiveView('events')} icon={<Icon name="code" className="w-4 h-4" />}>
                        Event Sheets
                    </TabButton>
                    <TabButton active={activeView === 'variables'} onClick={() => setActiveView('variables')} icon={<Icon name="variable" className="w-4 h-4" />}>
                        Object Variables
                    </TabButton>
                    <TabButton active={activeView === 'plugins'} onClick={() => setActiveView('plugins')} icon={<Icon name="plugin" className="w-4 h-4" />}>
                        Plugins & Effects
                    </TabButton>
                </div>
            </div>
            
            <main className="flex-grow overflow-hidden">
                {renderView()}
            </main>
        </div>
    );
};