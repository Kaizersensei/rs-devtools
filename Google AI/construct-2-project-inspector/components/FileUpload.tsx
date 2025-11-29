
import React, { useState, useCallback, useRef } from 'react';
import { Icon } from './Icon';

interface FileUploadProps {
  onFileSelect: (file: File) => void;
}

export const FileUpload: React.FC<FileUploadProps> = ({ onFileSelect }) => {
  const [isDragging, setIsDragging] = useState(false);
  const fileInputRef = useRef<HTMLInputElement>(null);

  const handleDragEnter = useCallback((e: React.DragEvent<HTMLDivElement>) => {
    e.preventDefault();
    e.stopPropagation();
    setIsDragging(true);
  }, []);

  const handleDragLeave = useCallback((e: React.DragEvent<HTMLDivElement>) => {
    e.preventDefault();
    e.stopPropagation();
    setIsDragging(false);
  }, []);

  const handleDragOver = useCallback((e: React.DragEvent<HTMLDivElement>) => {
    e.preventDefault();
    e.stopPropagation();
  }, []);

  const handleDrop = useCallback((e: React.DragEvent<HTMLDivElement>) => {
    e.preventDefault();
    e.stopPropagation();
    setIsDragging(false);
    if (e.dataTransfer.files && e.dataTransfer.files.length > 0) {
      onFileSelect(e.dataTransfer.files[0]);
    }
  }, [onFileSelect]);

  const handleFileChange = (e: React.ChangeEvent<HTMLInputElement>) => {
    if (e.target.files && e.target.files.length > 0) {
      onFileSelect(e.target.files[0]);
    }
  };

  const handleClick = () => {
    fileInputRef.current?.click();
  };

  const dragClass = isDragging ? 'border-cyan-400 bg-slate-800' : 'border-slate-700 hover:border-cyan-500';

  return (
    <div className="flex flex-col items-center justify-center w-full h-full">
        <div className="text-center mb-8">
            <h1 className="text-4xl font-bold text-slate-100">Construct 2 Project Inspector</h1>
            <p className="text-lg text-slate-400 mt-2">Upload a <code className="bg-slate-700 text-cyan-300 rounded-md px-2 py-1 text-base">.capx</code> file to analyze its contents.</p>
        </div>
        <div
            className={`w-full max-w-2xl h-80 flex flex-col items-center justify-center p-8 border-2 border-dashed rounded-xl transition-all duration-300 ${dragClass}`}
            onDragEnter={handleDragEnter}
            onDragLeave={handleDragLeave}
            onDragOver={handleDragOver}
            onDrop={handleDrop}
            onClick={handleClick}
        >
            <input
                ref={fileInputRef}
                type="file"
                className="hidden"
                accept=".capx"
                onChange={handleFileChange}
            />
            <div className="text-center pointer-events-none">
                <Icon name="upload" className="w-16 h-16 mx-auto text-slate-500" />
                <p className="mt-4 text-xl font-semibold text-slate-300">
                    Drag & drop your .capx file here
                </p>
                <p className="text-slate-500">or click to select a file</p>
            </div>
        </div>
    </div>
  );
};
