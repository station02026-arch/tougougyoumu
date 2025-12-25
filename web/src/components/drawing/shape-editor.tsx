'use client';

import { useState, useEffect, useRef } from 'react';
import { renderShape, ShapeCommand } from '@/lib/shape-renderer';
import { Button } from '@/components/ui/button';
import { Trash2, Plus, ArrowUp, ArrowDown, Move } from 'lucide-react';

interface ShapeEditorProps {
    initialJson?: string;
    onChange?: (json: string) => void;
}

export function ShapeEditor({ initialJson, onChange }: ShapeEditorProps) {
    const [commands, setCommands] = useState<ShapeCommand[]>([]);
    const canvasRef = useRef<HTMLCanvasElement>(null);
    const [width] = useState(400); // Fixed canvas size for editor
    const [height] = useState(400);

    const lastJsonRef = useRef<string>('');

    // Initialize from JSON
    useEffect(() => {
        if (initialJson) {
            try {
                // Normalize for comparison (ignore whitespace differences from different sources)
                const parsed = JSON.parse(initialJson);
                if (Array.isArray(parsed.commands)) {
                    const normalizedIncoming = JSON.stringify({ commands: parsed.commands });
                    const normalizedCurrent = JSON.stringify({ commands });

                    if (normalizedIncoming !== normalizedCurrent) {
                        // It's a real external change
                        setCommands(parsed.commands);
                        lastJsonRef.current = normalizedIncoming; // Mark as "known" to prevent echo
                    }
                }
            } catch (e) {
                console.error("Failed to parse initial JSON", e);
            }
        }
    }, [initialJson]);

    // Update Canvas & Notify Parent
    useEffect(() => {
        const canvas = canvasRef.current;
        if (canvas) {
            const ctx = canvas.getContext('2d');
            if (ctx) {
                renderShape(ctx, { commands }, { width, height, scale: 3.0, showGrid: true });
            }
        }

        // Notify parent only if changed significantly
        if (onChange) {
            const currentJsonObj = { commands };
            const normalizedCurrent = JSON.stringify(currentJsonObj);

            if (normalizedCurrent !== lastJsonRef.current) {
                // It's a real internal change
                const prettyJson = JSON.stringify(currentJsonObj, null, 2);
                onChange(prettyJson);
                lastJsonRef.current = normalizedCurrent;
            }
        }
    }, [commands, width, height]); // Removed onChange from deps to avoid function identity loops

    // --- Actions ---

    const addCommand = (type: ShapeCommand['type']) => {
        let newCmd: ShapeCommand;
        switch (type) {
            case 'line':
                newCmd = { type: 'line', x1: -10, y1: 0, x2: 10, y2: 0 };
                break;
            case 'rect':
                newCmd = { type: 'rect', x: -10, y: -5, w: 20, h: 10 };
                break;
            case 'circle':
                newCmd = { type: 'circle', cx: 0, cy: 0, r: 10 };
                break;
            case 'path':
                newCmd = { type: 'path', d: 'M -10,0 L 0,-10 L 10,0' };
                break;
        }
        setCommands([...commands, newCmd]);
    };

    const updateCommand = (index: number, field: string, value: string | number) => {
        const newCommands = [...commands];
        const cmd = { ...newCommands[index] } as any;

        // Auto convert numbers
        if (field !== 'd' && field !== 'type') {
            cmd[field] = Number(value);
        } else {
            cmd[field] = value;
        }

        newCommands[index] = cmd;
        setCommands(newCommands);
    };

    const deleteCommand = (index: number) => {
        const newCommands = [...commands];
        newCommands.splice(index, 1);
        setCommands(newCommands);
    };

    const moveCommand = (index: number, direction: -1 | 1) => {
        if (index + direction < 0 || index + direction >= commands.length) return;
        const newCommands = [...commands];
        const temp = newCommands[index];
        newCommands[index] = newCommands[index + direction];
        newCommands[index + direction] = temp;
        setCommands(newCommands);
    };

    return (
        <div className="grid grid-cols-1 lg:grid-cols-2 gap-6 border rounded-lg p-6 bg-white shadow-sm">
            {/* Left: Canvas Area */}
            <div className="flex flex-col items-center">
                <div className="mb-2 font-semibold text-gray-700">Canvas Preview</div>
                <div className="border rounded bg-slate-50 shadow-inner overflow-hidden">
                    <canvas
                        ref={canvasRef}
                        width={width}
                        height={height}
                        className="block max-w-full h-auto"
                    />
                </div>
                <div className="mt-2 text-xs text-gray-400">
                    Grid: 10px / Scale: 3.0 / Center: (0,0)
                </div>
            </div>

            {/* Right: Tools & List */}
            <div className="flex flex-col h-[500px]">
                {/* Toolbar */}
                <div className="mb-4 flex flex-wrap gap-2 pb-4 border-b">
                    <Button type="button" variant="outline" size="sm" onClick={() => addCommand('line')}>
                        <Plus className="w-3 h-3 mr-1" /> Line
                    </Button>
                    <Button type="button" variant="outline" size="sm" onClick={() => addCommand('rect')}>
                        <Plus className="w-3 h-3 mr-1" /> Rect
                    </Button>
                    <Button type="button" variant="outline" size="sm" onClick={() => addCommand('circle')}>
                        <Plus className="w-3 h-3 mr-1" /> Circle
                    </Button>
                    <Button type="button" variant="outline" size="sm" onClick={() => addCommand('path')}>
                        <Plus className="w-3 h-3 mr-1" /> Path
                    </Button>
                </div>

                {/* Command List */}
                <div className="flex-1 overflow-y-auto space-y-3 pr-2">
                    {commands.length === 0 && (
                        <div className="text-center text-gray-400 py-8 italic">
                            No commands yet. Add one from above.
                        </div>
                    )}

                    {commands.map((cmd, idx) => (
                        <div key={idx} className="border rounded p-3 bg-gray-50 text-sm">
                            <div className="flex justify-between items-center mb-2">
                                <div className="font-bold text-gray-700 flex items-center">
                                    <span className="bg-gray-200 text-gray-600 rounded-full w-5 h-5 flex items-center justify-center text-xs mr-2">
                                        {idx + 1}
                                    </span>
                                    {cmd.type.toUpperCase()}
                                </div>
                                <div className="flex items-center gap-1">
                                    <button type="button" onClick={() => moveCommand(idx, -1)} className="p-1 hover:bg-gray-200 rounded text-gray-500 disabled:opacity-30" disabled={idx === 0}>
                                        <ArrowUp className="w-3 h-3" />
                                    </button>
                                    <button type="button" onClick={() => moveCommand(idx, 1)} className="p-1 hover:bg-gray-200 rounded text-gray-500 disabled:opacity-30" disabled={idx === commands.length - 1}>
                                        <ArrowDown className="w-3 h-3" />
                                    </button>
                                    <button type="button" onClick={() => deleteCommand(idx)} className="p-1 hover:bg-red-100 rounded text-red-500 ml-1">
                                        <Trash2 className="w-3 h-3" />
                                    </button>
                                </div>
                            </div>

                            {/* Inputs based on Type */}
                            <div className="grid grid-cols-2 gap-2">
                                {cmd.type === 'line' && (
                                    <>
                                        <InputGroup label="x1" value={cmd.x1} onChange={v => updateCommand(idx, 'x1', v)} />
                                        <InputGroup label="y1" value={cmd.y1} onChange={v => updateCommand(idx, 'y1', v)} />
                                        <InputGroup label="x2" value={cmd.x2} onChange={v => updateCommand(idx, 'x2', v)} />
                                        <InputGroup label="y2" value={cmd.y2} onChange={v => updateCommand(idx, 'y2', v)} />
                                    </>
                                )}
                                {cmd.type === 'rect' && (
                                    <>
                                        <InputGroup label="x" value={cmd.x} onChange={v => updateCommand(idx, 'x', v)} />
                                        <InputGroup label="y" value={cmd.y} onChange={v => updateCommand(idx, 'y', v)} />
                                        <InputGroup label="w" value={cmd.w} onChange={v => updateCommand(idx, 'w', v)} />
                                        <InputGroup label="h" value={cmd.h} onChange={v => updateCommand(idx, 'h', v)} />
                                    </>
                                )}
                                {cmd.type === 'circle' && (
                                    <>
                                        <InputGroup label="cx" value={cmd.cx} onChange={v => updateCommand(idx, 'cx', v)} />
                                        <InputGroup label="cy" value={cmd.cy} onChange={v => updateCommand(idx, 'cy', v)} />
                                        <InputGroup label="r" value={cmd.r} onChange={v => updateCommand(idx, 'r', v)} />
                                    </>
                                )}
                                {cmd.type === 'path' && (
                                    <div className="col-span-2">
                                        <label className="text-xs text-gray-500 block mb-1">d (SVG Path)</label>
                                        <input
                                            type="text"
                                            value={cmd.d}
                                            onChange={e => updateCommand(idx, 'd', e.target.value)}
                                            className="w-full border rounded px-2 py-1 bg-white font-mono text-xs"
                                        />
                                    </div>
                                )}
                            </div>
                        </div>
                    ))}
                </div>
            </div>
        </div>
    );
}

function InputGroup({ label, value, onChange }: { label: string, value: number, onChange: (val: string) => void }) {
    return (
        <div>
            <label className="text-xs text-gray-500 block mb-1">{label}</label>
            <input
                type="number"
                value={value}
                onChange={e => onChange(e.target.value)}
                step="1"
                className="w-full border rounded px-2 py-1 bg-white"
            />
        </div>
    );
}
