
import React, { useState, useCallback } from 'react';
import { FileUpload } from './components/FileUpload';
import { ProjectViewer } from './components/ProjectViewer';
import { parseCapx } from './services/c2Parser';
import type { ParsedC2Project } from './types';
import { Icon } from './components/Icon';

type AppState = 'idle' | 'loading' | 'success' | 'error';

export default function App(): React.ReactElement {
  const [appState, setAppState] = useState<AppState>('idle');
  const [projectData, setProjectData] = useState<ParsedC2Project | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [fileName, setFileName] = useState<string>('');

  const handleFile = useCallback(async (file: File) => {
    if (!file || !file.name.endsWith('.capx')) {
      setError('Invalid file type. Please upload a .capx file.');
      setAppState('error');
      return;
    }

    setAppState('loading');
    setError(null);
    setProjectData(null);
    setFileName(file.name);

    try {
      const data = await parseCapx(file);
      setProjectData(data);
      setAppState('success');
    } catch (e) {
      console.error(e);
      const errorMessage = e instanceof Error ? e.message : 'An unknown error occurred during parsing.';
      setError(`Failed to parse project: ${errorMessage}`);
      setAppState('error');
    }
  }, []);

  const handleReset = useCallback(() => {
    setAppState('idle');
    setProjectData(null);
    setError(null);
    setFileName('');
  }, []);


  const renderContent = () => {
    switch (appState) {
      case 'loading':
        return (
          <div className="flex flex-col items-center justify-center text-center h-full">
            <Icon name="loader" className="w-16 h-16 animate-spin text-cyan-400 mb-4" />
            <h2 className="text-2xl font-semibold text-slate-200">Inspecting Project</h2>
            <p className="text-slate-400 mt-2">{fileName}</p>
          </div>
        );
      case 'success':
        return projectData ? (
          <ProjectViewer project={projectData} fileName={fileName} onReset={handleReset} />
        ) : null;
      case 'error':
        return (
          <div className="flex flex-col items-center justify-center text-center h-full bg-slate-800/50 p-8 rounded-lg border border-red-500/30">
             <Icon name="error" className="w-16 h-16 text-red-400 mb-4" />
            <h2 className="text-2xl font-semibold text-red-300">Analysis Failed</h2>
            <p className="text-slate-400 mt-2 max-w-md">{error}</p>
            <button
              onClick={handleReset}
              className="mt-6 bg-cyan-500 hover:bg-cyan-400 text-slate-900 font-bold py-2 px-4 rounded-md transition-colors duration-200 flex items-center gap-2"
            >
              <Icon name="upload" className="w-5 h-5" />
              Try Again
            </button>
          </div>
        );
      case 'idle':
      default:
        return <FileUpload onFileSelect={handleFile} />;
    }
  };

  return (
    <div className="min-h-screen bg-slate-900 font-sans p-4 sm:p-6 lg:p-8 flex flex-col items-center justify-center">
        <main className="w-full max-w-7xl h-[90vh] flex flex-col">
            {renderContent()}
        </main>
    </div>
  );
}
