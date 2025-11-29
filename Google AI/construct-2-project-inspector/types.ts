export interface C2Variable {
  name: string;
  type: string;
  description: string;
}

export interface C2Plugin {
  name: string;
  id: string;
}

export interface C2Effect {
    name: string;
    id: string;
}

export interface C2Event {
    type: 'event' | 'group' | 'comment' | 'empty';
    conditions: C2Condition[];
    actions: C2Action[];
    subEvents: C2Event[];
    text: string;
    disabled: boolean;
}

export interface C2Condition {
    text: string;
    inverted: boolean;
}

export interface C2Action {
    text: string;
}

export interface C2Reference {
    sheet: string;
    eventText: string;
}

export interface C2VariableWithRefs extends C2Variable {
    references: C2Reference[];
}

export interface C2ObjectType {
    name: string;
    plugins: C2Plugin[];
    effects: C2Effect[];
    variables: C2VariableWithRefs[];
}

export interface C2EventSheet {
    name:string;
    events: C2Event[];
}

export interface C2ProjectFile {
    name: string;
    type: 'object' | 'layout' | 'eventsheet' | 'unknown';
}

export interface C2Folder {
    name: string;
    files: C2ProjectFile[];
    subfolders: C2Folder[];
}

export interface ParsedC2Project {
    projectName: string;
    objectTypes: C2ObjectType[];
    eventSheets: C2EventSheet[];
    folderStructure: C2Folder[];
}