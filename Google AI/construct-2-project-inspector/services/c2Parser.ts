import type { ParsedC2Project, C2ObjectType, C2EventSheet, C2Event, C2Condition, C2Action, C2Reference, C2VariableWithRefs, C2Folder, C2ProjectFile } from '../types';

declare var JSZip: any;

function sanitizeText(text: string): string {
    return text.replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/\"(.*?)\"/g, '<strong class="text-amber-300">"$1"</strong>');
}

function parseEvent(eventBlock: Element, objectTypes: C2ObjectType[], sheetName: string): C2Event {
    const eventType = eventBlock.getAttribute('type') || 'event';
    const disabled = eventBlock.getAttribute('disabled') === '1';

    if (eventType.includes('comment')) {
        const titleEl = eventBlock.getElementsByTagName('title')[0] || eventBlock.getElementsByTagName('param')[0];
        return {
            type: 'comment',
            text: titleEl?.textContent || '',
            conditions: [], actions: [], subEvents: [],
            disabled
        };
    }
    
    if (eventType.includes('group')) {
        const titleEl = eventBlock.getElementsByTagName('title')[0];
        const eventListEl = eventBlock.getElementsByTagName('event-list')[0];
        const subEvents = eventListEl 
            ? Array.from(eventListEl.children).filter(el => el.tagName === 'event-block').map(sub => parseEvent(sub, objectTypes, sheetName))
            : [];

        return {
            type: 'group',
            text: titleEl?.textContent || 'Event Group',
            conditions: [], actions: [], 
            subEvents,
            disabled
        }
    }

    if (eventType === 'empty-event') {
        return { type: 'empty', text: '', conditions: [], actions: [], subEvents: [], disabled: false };
    }
    
    const getParamsText = (el: Element): string => {
        return Array.from(el.getElementsByTagName('param')).map(p => {
            const valueEl = p.getElementsByTagName('value')[0];
            const text = valueEl ? valueEl.textContent : p.textContent;
            return sanitizeText(text || '');
        }).join(', ');
    }

    const conditionsEl = eventBlock.getElementsByTagName('conditions')[0];
    const conditions: C2Condition[] = conditionsEl 
        ? Array.from(conditionsEl.getElementsByTagName('condition')).map(condEl => {
            const objectName = condEl.getAttribute('object-name') || 'System';
            const typeName = condEl.getAttribute('type-name');
            const params = getParamsText(condEl);
            const inverted = condEl.getAttribute('inverted') === '1';

            const objectSpan = `<span class="text-cyan-400">${objectName}</span>`;
            const typeSpan = `<span class="text-purple-300">${typeName}</span>`;

            return { text: `${objectSpan} | ${typeSpan}(${params})`, inverted };
        }) 
        : [];

    const actionsEl = eventBlock.getElementsByTagName('actions')[0];
    const actions: C2Action[] = actionsEl
        ? Array.from(actionsEl.getElementsByTagName('action')).map(actEl => {
            const objectName = actEl.getAttribute('object-name') || 'System';
            const typeName = actEl.getAttribute('type-name');
            const params = getParamsText(actEl);
            
            const objectSpan = `<span class="text-green-400">${objectName}</span>`;
            const typeSpan = `<span class="text-purple-300">${typeName}</span>`;

            return { text: `${objectSpan} | ${typeSpan}(${params})` };
        })
        : [];

    const eventListEl = eventBlock.getElementsByTagName('event-list')[0];
    const subEvents = eventListEl
        ? Array.from(eventListEl.children).filter(el => el.tagName === 'event-block').map(sub => parseEvent(sub, objectTypes, sheetName))
        : [];

    const allConditionsText = conditions.map(c=>c.text).join(' ');
    const allActionsText = actions.map(a=>a.text).join(' ');
    
    // Find variable references
    objectTypes.forEach(obj => {
        obj.variables.forEach(variable => {
            const regex = new RegExp(`\\b${obj.name}\\.${variable.name}\\b`, 'g');
            if (regex.test(allConditionsText) || regex.test(allActionsText)) {
                variable.references.push({
                    sheet: sheetName,
                    eventText: conditions.length > 0 ? conditions[0].text : (actions.length > 0 ? actions[0].text : 'Sub-event condition')
                });
            }
        });
    });

    return { type: 'event', text: '', conditions, actions, subEvents, disabled };
}

function parseFolder(folderEl: Element): C2Folder {
    const name = folderEl.getAttribute('name') || 'Unknown Folder';
    
    const files: C2ProjectFile[] = Array.from(folderEl.children).filter(c => c.tagName.toLowerCase() === 'file').map(fileEl => {
        const fileName = fileEl.getAttribute('name') || 'Unknown File';
        const fileTypeAttr = fileEl.getAttribute('type');
        let type: C2ProjectFile['type'] = 'unknown';
        if (fileTypeAttr === 'object') type = 'object';
        else if (fileTypeAttr === 'layout') type = 'layout';
        else if (fileTypeAttr === 'eventsheet') type = 'eventsheet';

        return { name: fileName, type };
    });

    const subfolders: C2Folder[] = Array.from(folderEl.children).filter(c => c.tagName.toLowerCase() === 'folder').map(subfolderEl => parseFolder(subfolderEl));

    return { name, files, subfolders };
}

export async function parseCapx(file: File): Promise<ParsedC2Project> {
    const zip = await JSZip.loadAsync(file);
    
    console.log('Files found in archive:', Object.keys(zip.files));

    const projFiles = zip.filter((path: string) => path.toLowerCase().endsWith('.caproj'));

    if (projFiles.length === 0) {
        throw new Error('A .caproj file was not found in the archive. Is this a valid Construct 2 project?');
    }

    const projFile = projFiles[0];
    const xmlString = await projFile.async('string');
    const parser = new DOMParser();
    const xmlDoc = parser.parseFromString(xmlString, 'application/xml');
    const rootElement = xmlDoc.documentElement;

    if (!rootElement || rootElement.tagName === 'parsererror') {
        throw new Error('Could not parse XML document. The .caproj file might be corrupt or malformed.');
    }

    const nameEl = rootElement.getElementsByTagName('name')[0];
    const projectName = nameEl?.textContent || 'Untitled Project';

    const objectTypes: C2ObjectType[] = Array.from(rootElement.getElementsByTagName('object-type')).map(el => {
        const name = el.getAttribute('name') || 'UnknownObject';
        
        const variables: C2VariableWithRefs[] = Array.from(el.getElementsByTagName('instance-variable')).map(v => ({
            name: v.getAttribute('name') || 'var',
            type: v.getAttribute('type') || 'number',
            description: v.getAttribute('description') || v.getElementsByTagName('description')[0]?.textContent || '',
            references: []
        }));

        const mainPlugin = el.getElementsByTagName('plugin')[0];
        
        const behaviors = Array.from(el.getElementsByTagName('behavior-type')).map(p => ({
            name: p.getAttribute('name') || 'Unknown Behavior',
            id: p.getAttribute('behavior-id') || 'unknown-id'
        }));
        
        const plugins = mainPlugin ? [{ name: mainPlugin.textContent || 'Plugin', id: mainPlugin.getAttribute('id') || 'unknown' }, ...behaviors] : behaviors;

        const effects = Array.from(el.getElementsByTagName('effect')).map(e => ({
            name: e.getElementsByTagName('name')[0]?.textContent || 'Unknown Effect',
            id: e.getElementsByTagName('effect-type')[0]?.textContent || 'unknown-id'
        }));

        return { name, variables, plugins, effects };
    });
    
    const projectFileListRoot = rootElement.getElementsByTagName('project-file-list')[0];
    const folderStructure: C2Folder[] = projectFileListRoot
        ? Array.from(projectFileListRoot.children).filter(c => c.tagName.toLowerCase() === 'folder').map(folderEl => parseFolder(folderEl))
        : [];
        
    const eventSheetsRoot = rootElement.getElementsByTagName('event-sheets')[0];
    const eventSheetElements = eventSheetsRoot ? Array.from(eventSheetsRoot.getElementsByTagName('eventsheet')) : [];
    const eventSheetFiles = eventSheetElements
        .map(el => {
            const filename = (el.textContent || '').trim();
            if (!filename || !filename.toLowerCase().endsWith('.xml')) {
                 return null;
            }
            const name = filename.substring(0, filename.lastIndexOf('.'));
            return {
                name: name,
                path: `events/${filename}`
            };
        })
        .filter((file): file is { name: string; path: string } => file !== null);


    const eventSheets: C2EventSheet[] = [];

    for (const sheetFile of eventSheetFiles) {
        const eventXmlFile = zip.file(sheetFile.path);
        if (eventXmlFile) {
            const eventXmlString = await eventXmlFile.async('string');
            const eventXmlDoc = parser.parseFromString(eventXmlString, 'application/xml');
            const eventList = eventXmlDoc.getElementsByTagName('event-list')[0];
            const events = eventList 
                ? Array.from(eventList.children).filter(el => el.tagName === 'event-block').map(eventBlock => parseEvent(eventBlock, objectTypes, sheetFile.name))
                : [];
            eventSheets.push({ name: sheetFile.name, events });
        } else {
            console.warn(`Event sheet file not found in archive: ${sheetFile.path}`);
        }
    }
    
    objectTypes.sort((a, b) => a.name.localeCompare(b.name));

    return { projectName, objectTypes, eventSheets, folderStructure };
}