'use client';

import { useState, useCallback } from 'react';
import { DrawingCanvas, DrawingElement } from './drawing-canvas';
import { Button } from '@/components/ui/button';
import { Save, RefreshCw } from 'lucide-react';
import { updateDrawing } from '@/app/actions/drawing';

interface DrawingEditorProps {
    initialElements: DrawingElement[];
    projectId: string;
    materialMap?: Record<string, { name: string; size: string | null; display_name?: string }>;
}

export function DrawingEditor({ initialElements, projectId, materialMap }: DrawingEditorProps) {
    const [elements, setElements] = useState<DrawingElement[]>(initialElements);
    const [isSaving, setIsSaving] = useState(false);
    const [hasUnsavedChanges, setHasUnsavedChanges] = useState(false);

    const handleElementChange = useCallback((updatedElement: DrawingElement) => {
        setElements(prev => prev.map(el => el.id === updatedElement.id ? updatedElement : el));
        setHasUnsavedChanges(true);
    }, []);

    const handleSave = async () => {
        setIsSaving(true);
        try {
            await updateDrawing(projectId, elements);
            setHasUnsavedChanges(false);
            alert("保存しました");
        } catch (e) {
            console.error(e);
            alert("保存失敗しました");
        } finally {
            setIsSaving(false);
        }
    };

    const [showBulkSize, setShowBulkSize] = useState(false);
    const [bulkSize, setBulkSize] = useState(12);

    const handleBulkSizeUpdate = () => {
        const newElements = elements.map(el => ({
            ...el,
            properties: {
                ...el.properties,
                fontSize: bulkSize
            }
        }));
        setElements(newElements);
        setHasUnsavedChanges(true);
        setShowBulkSize(false);
    };

    return (
        <div className="space-y-4">
            <div className="flex justify-between items-center">
                <div className="flex items-center gap-2">
                    <h2 className="text-xl font-semibold">配管図面 (編集モード)</h2>
                    {hasUnsavedChanges && <span className="text-xs text-amber-600 font-bold">● 未保存の変更</span>}
                </div>
                <div className="flex gap-2">
                    <div className="relative">
                        <Button
                            variant="outline"
                            size="sm"
                            onClick={() => setShowBulkSize(!showBulkSize)}
                        >
                            文字サイズ一括
                        </Button>
                        {showBulkSize && (
                            <div className="absolute top-full right-0 mt-2 bg-white border shadow-lg p-3 rounded z-20 w-48">
                                <h4 className="text-sm font-bold mb-2">一括文字サイズ変更</h4>
                                <div className="flex items-center gap-2 mb-2">
                                    <input
                                        type="number"
                                        value={bulkSize}
                                        onChange={e => setBulkSize(Number(e.target.value))}
                                        className="border rounded w-16 px-1"
                                        min={8} max={40}
                                    />
                                    <span className="text-sm">px</span>
                                </div>
                                <Button size="sm" className="w-full" onClick={handleBulkSizeUpdate}>適用</Button>
                            </div>
                        )}
                    </div>

                    <Button
                        onClick={handleSave}
                        disabled={isSaving || !hasUnsavedChanges}
                        size="sm"
                    >
                        {isSaving ? <RefreshCw className="w-4 h-4 mr-2 animate-spin" /> : <Save className="w-4 h-4 mr-2" />}
                        保存
                    </Button>
                </div>
            </div>

            <div className="border rounded-lg overflow-hidden bg-white shadow-sm w-full relative" style={{ aspectRatio: '4/3' }}>
                <DrawingCanvas
                    elements={elements}
                    onElementChange={handleElementChange}
                    editable={true}
                    materialMap={materialMap}
                />
            </div>

            <div className="text-xs text-gray-500">
                ヒント: ラベルをドラッグして移動、ダブルクリックでテキスト編集が可能です。
            </div>
        </div>
    );
}
