'use client';

import { useState, useEffect } from 'react';
import { createClient } from '@/lib/supabase/client';
import { useRouter, useSearchParams } from 'next/navigation';
import { Button } from '@/components/ui/button';
import { Header } from '@/components/layout/header';
import { ChevronLeft, Trash2, Plus } from 'lucide-react';
import Link from 'next/link';

import { ShapeEditor } from '@/components/drawing/shape-editor';
import { SHAPE_TEMPLATES } from '@/lib/shape-templates';

export function NewDrawingMasterContent({ menuGroups }: { menuGroups: DrawingMenuGroup[] }) {
    const router = useRouter();
    const searchParams = useSearchParams();
    const sourceMaterialId = searchParams.get('source_material_id');

    const [loading, setLoading] = useState(false);
    const [error, setError] = useState<string | null>(null);

    // Form States (Family Level)
    const [category, setCategory] = useState('');
    const [shapeType, setShapeType] = useState('');
    const [menuGroupId, setMenuGroupId] = useState<string>('');
    const [generatedName, setGeneratedName] = useState('');
    const [isNameManuallyEdited, setIsNameManuallyEdited] = useState(false);

    // Default Master State
    const [shapeData, setShapeData] = useState('');
    const [connectionRules, setConnectionRules] = useState<any>({ ports: [] });

    // Derived from source material for guessing
    const [sourceSize, setSourceSize] = useState('');

    // Port Management
    const addPort = () => {
        setConnectionRules({
            ...connectionRules,
            ports: [...(connectionRules.ports || []), { name: '', type: '', size: sourceSize || '', gender: '' }]
        });
    };

    const removePort = (index: number) => {
        const newPorts = [...(connectionRules.ports || [])];
        newPorts.splice(index, 1);
        setConnectionRules({ ...connectionRules, ports: newPorts });
    };

    const updatePort = (index: number, field: string, value: string) => {
        const newPorts = [...(connectionRules.ports || [])];
        const port = { ...newPorts[index], [field]: value };

        // Auto-derive gender from type
        if (field === 'type') {
            if (['male', 'pmale', 'gmale', 'r', 'tsr'].includes(value)) port.gender = 'male';
            else if (['female', 'pfemale', 'gfemale', 'rc', 'tsrc'].includes(value)) port.gender = 'female';
            else if (value === 'flange') port.gender = 'neutral';
            else port.gender = 'unknown';
        }

        newPorts[index] = port;
        setConnectionRules({ ...connectionRules, ports: newPorts });
    };

    // Mapping for Shape Type to Japanese Label
    const shapeTypeLabels: Record<string, string> = {
        'pipe': 'パイプ',
        'elbow': 'エルボ',
        'tee': 'チーズ',
        'cap': 'キャップ',
        'socket': 'ソケット',
        'reducing_socket': '異径ソケット',
        'valve': '逆止付',
        'eras_male': 'エラス(オス)',
        'eras_female': 'エラス(メス)',
        'eras_meter': 'エラス(メーター)',
        'other': 'その他',
    };

    // Auto-generate name effect
    useEffect(() => {
        if (isNameManuallyEdited) return; // Skip if manually edited

        const shapeLabel = shapeTypeLabels[shapeType] || '';
        let newName = '';
        if (category && shapeLabel) {
            newName = `${category} ${shapeLabel}`;
        } else {
            const parts = [category, shapeLabel].filter(Boolean);
            newName = parts.join(' ');
        }
        setGeneratedName(newName);

        // Auto-fill Shape Data Template
        if (shapeType && SHAPE_TEMPLATES[shapeType]) {
            // Only auto-fill if currently empty or we want to overwrite? 
            // Let's prompt or simple check if empty for now to avoid accidental overwrites
            setShapeData(JSON.stringify(SHAPE_TEMPLATES[shapeType].shape_data, null, 2));
            setConnectionRules(SHAPE_TEMPLATES[shapeType].connection_rules);
        }
    }, [category, shapeType]);
    // Note: Added shapeData to dependency? No, we don't want to re-run if shapeData edits.
    // Ideally separate effect for shapeType change.

    useEffect(() => {
        const fetchSourceMaterial = async () => {
            if (!sourceMaterialId) return;
            const supabase = createClient();
            const { data, error } = await supabase
                .from('materials')
                .select('name, category, size')
                .eq('id', sourceMaterialId)
                .single();

            if (data) {
                // Attempt to guess category from name
                let guessedCategory = '';
                if (data.name.includes('HIVP')) guessedCategory = 'HIVP';
                else if (data.name.includes('VP')) guessedCategory = 'VP';
                else if (data.name.includes('ポリ')) guessedCategory = 'ポリパイプ';
                else if (data.name.includes('鉄')) guessedCategory = '鉄管';
                else if (data.category) guessedCategory = data.category;

                setCategory(guessedCategory);
                setSourceSize(data.size);
            }
        };
        fetchSourceMaterial();
    }, [sourceMaterialId]);

    const handleSubmit = async (e: React.FormEvent<HTMLFormElement>) => {
        e.preventDefault();
        setLoading(true);
        setError(null);

        // Don't read raw shape_data from FormData since we have state
        // const shapeDataStr = formData.get('shape_data') as string;

        if (!generatedName || !shapeType) {
            setError('必須項目を入力してください');
            setLoading(false);
            return;
        }

        let parsedShapeData = {};
        try {
            if (shapeData) parsedShapeData = JSON.parse(shapeData);
        } catch (e) {
            setError('JSON形式が正しくありません (形状データ)');
            setLoading(false);
            return;
        }

        const supabase = createClient();

        // 1. Create Drawing Family
        const { data: newFamily, error: familyError } = await supabase
            .from('drawing_families')
            .insert({
                name: generatedName,
                category,
                shape_type: shapeType,
                menu_group_id: menuGroupId ? parseInt(menuGroupId) : null,
            })
            .select()
            .single();

        if (familyError) {
            setError(familyError.message);
            setLoading(false);
            return;
        }

        // 2. Create Default Drawing Master (Child)
        const { data: newMaster, error: masterError } = await supabase
            .from('drawing_masters')
            .insert({
                drawing_family_id: newFamily.id,
                size: null, // Default variant
                shape_data: parsedShapeData,
                connection_rules: connectionRules,
                name: generatedName + " (Default)",
                category,
                shape_type: shapeType
            })
            .select()
            .single();

        if (masterError) {
            setError("Failed to create default master: " + masterError.message);
            setLoading(false);
            return;
        }

        // 3. Link source material if applicable
        if (sourceMaterialId && newFamily) {
            const { data: matData } = await supabase
                .from('materials')
                .select('product_model_id')
                .eq('id', sourceMaterialId)
                .single();

            if (matData?.product_model_id) {
                await supabase
                    .from('product_models')
                    .update({ drawing_family_id: newFamily.id })
                    .eq('id', matData.product_model_id);
            } else {
                await supabase
                    .from('materials')
                    .update({ drawing_master_id: newMaster.id })
                    .eq('id', sourceMaterialId);
            }
        }

        router.push('/drawing-masters');
        router.refresh();
    };

    return (
        <div className="flex min-h-screen flex-col">
            <Header />
            <main className="flex-1 container py-8">
                <div className="mb-6">
                    <Link
                        href="/drawing-masters"
                        className="inline-flex items-center text-sm text-gray-500 hover:text-gray-900 mb-4"
                    >
                        <ChevronLeft className="w-4 h-4 mr-1" />
                        一覧に戻る
                    </Link>
                    <h1 className="text-3xl font-bold tracking-tight">新規作図マスタ登録 (Family)</h1>
                </div>

                <div className="max-w-5xl border rounded-lg p-8 bg-white text-gray-900 shadow-sm">
                    {error && (
                        <div className="mb-4 p-4 bg-red-50 text-red-600 rounded-md">
                            {error}
                        </div>
                    )}

                    <form onSubmit={handleSubmit} className="space-y-6">
                        <div className="grid grid-cols-2 gap-4">
                            <div className="space-y-2">
                                <label htmlFor="category" className="text-sm font-medium leading-none">
                                    種類 (Category)
                                </label>
                                <select
                                    id="category"
                                    name="category"
                                    value={category}
                                    onChange={(e) => setCategory(e.target.value)}
                                    className="flex h-10 w-full rounded-md border border-gray-200 bg-white px-3 py-2 text-sm ring-offset-background placeholder:text-gray-400 focus:outline-none focus:ring-2 focus:ring-ring focus:ring-offset-2 disabled:cursor-not-allowed disabled:opacity-50"
                                >
                                    <option value="">選択してください</option>
                                    <option value="HIVP">HIVP</option>
                                    <option value="VP">VP</option>
                                    <option value="ポリパイプ">ポリパイプ</option>
                                    <option value="鉄管">鉄管</option>
                                    <option value="バルブ">バルブ</option>
                                    <option value="その他">その他</option>
                                </select>
                            </div>
                            <div className="space-y-2">
                                <label htmlFor="shape_type" className="text-sm font-medium leading-none">
                                    形状 (Shape)
                                </label>
                                <select
                                    id="shape_type"
                                    name="shape_type"
                                    value={shapeType}
                                    onChange={(e) => setShapeType(e.target.value)}
                                    required
                                    className="flex h-10 w-full rounded-md border border-input bg-background px-3 py-2 text-sm ring-offset-background placeholder:text-muted-foreground focus:outline-none focus:ring-2 focus:ring-ring focus:ring-offset-2 disabled:cursor-not-allowed disabled:opacity-50"
                                >
                                    <option value="">選択してください</option>
                                    {Object.entries(shapeTypeLabels).map(([key, label]) => (
                                        <option key={key} value={key}>{label} ({key})</option>
                                    ))}
                                </select>
                            </div>
                        </div>

                        <div className="space-y-2">
                            <label htmlFor="menu_group_id" className="text-sm font-medium leading-none">
                                メニューグループ (Optional)
                            </label>
                            <select
                                id="menu_group_id"
                                name="menu_group_id"
                                value={menuGroupId}
                                onChange={(e) => setMenuGroupId(e.target.value)}
                                className="flex h-10 w-full rounded-md border border-input bg-background px-3 py-2 text-sm ring-offset-background placeholder:text-muted-foreground focus:outline-none focus:ring-2 focus:ring-ring focus:ring-offset-2 disabled:cursor-not-allowed disabled:opacity-50"
                            >
                                <option value="">選択なし (標準/単独ボタン)</option>
                                {menuGroups.map((group) => (
                                    <option key={group.id} value={group.id}>
                                        {group.name} ({group.category})
                                    </option>
                                ))}
                            </select>
                            <p className="text-xs text-gray-500">
                                複数のファミリーをまとめて１つの展開ボタンにする場合に選択します (例: Eras)。
                            </p>
                        </div>

                        <div className="space-y-2">
                            <label htmlFor="name" className="text-sm font-medium leading-none">
                                名称 (Family Name - 自動生成/任意)
                            </label>
                            <input
                                id="name"
                                name="name"
                                type="text"
                                value={generatedName}
                                onChange={(e) => {
                                    setGeneratedName(e.target.value);
                                    setIsNameManuallyEdited(true);
                                }}
                                className="flex h-10 w-full rounded-md border border-input bg-white px-3 py-2 text-sm ring-offset-background placeholder:text-muted-foreground focus:outline-none focus:ring-2 focus:ring-ring focus:ring-offset-2 disabled:cursor-not-allowed disabled:opacity-50"
                            />
                        </div>

                        <div className="border-t pt-4 mt-6">
                            <h3 className="font-semibold mb-4">デフォルト形状データ (共通)</h3>
                            <div className="space-y-2">
                                <label htmlFor="shape_data" className="text-sm font-medium leading-none peer-disabled:cursor-not-allowed peer-disabled:opacity-70">
                                    形状データ (JSON)
                                </label>

                                <div className="mb-4">
                                    <ShapeEditor
                                        initialJson={shapeData}
                                        onChange={(json) => setShapeData(json)}
                                    />

                                    <details className="mt-4 border rounded bg-gray-50 p-2">
                                        <summary className="text-xs text-gray-500 cursor-pointer select-none">Advanced: Raw JSON</summary>
                                        <textarea
                                            id="shape_data"
                                            name="shape_data"
                                            value={shapeData}
                                            onChange={(e) => setShapeData(e.target.value)}
                                            rows={5}
                                            placeholder='{"type": "path", "d": "M..."}'
                                            className="flex min-h-[80px] w-full rounded-md border border-input bg-background px-3 py-2 text-sm mt-2 font-mono"
                                        />
                                    </details>
                                </div>
                            </div>

                            <div className="space-y-4 border p-4 rounded-md mt-4">
                                <label className="text-sm font-medium leading-none">
                                    接続ルール (Connection Rules)
                                </label>
                                <div className="space-y-4">
                                    {(connectionRules.ports || []).map((port: any, index: number) => (
                                        <div key={index} className="flex gap-2 items-end border-b pb-4">
                                            <div className="w-24">
                                                <label className="text-xs">Port Name</label>
                                                <input
                                                    value={port.name || `Port ${index + 1}`}
                                                    onChange={(e) => updatePort(index, 'name', e.target.value)}
                                                    className="flex h-9 w-full rounded-md border border-input bg-background px-3 py-1 text-sm"
                                                />
                                            </div>
                                            <div className="flex-1">
                                                <label className="text-xs">Type</label>
                                                <select
                                                    value={port.type}
                                                    onChange={(e) => updatePort(index, 'type', e.target.value)}
                                                    className="flex h-9 w-full rounded-md border border-input bg-background px-3 py-1 text-sm"
                                                >
                                                    <option value="">Select Type</option>
                                                    <option value="male">オス (パイプ)</option>
                                                    <option value="female">メス (受口)</option>
                                                    <option value="pmale">ポリオス</option>
                                                    <option value="pfemale">ポリメス</option>
                                                    <option value="gmale">平行オス (G)</option>
                                                    <option value="gfemale">平行メス (G)</option>
                                                    <option value="r">テーパーオス (R)</option>
                                                    <option value="rc">テーパーメス (Rc)</option>
                                                    <option value="tsr">テーパーオス (VP)</option>
                                                    <option value="tsrc">テーパーメス (VP)</option>
                                                    <option value="flange">フランジ</option>
                                                </select>
                                            </div>

                                            <div className="w-20">
                                                <div className="text-sm py-2 px-1">{port.gender || '-'}</div>
                                            </div>
                                            <Button
                                                type="button"
                                                variant="ghost"
                                                size="icon"
                                                onClick={() => removePort(index)}
                                                className="text-red-500"
                                            >
                                                <Trash2 className="h-4 w-4" />
                                            </Button>
                                        </div>
                                    ))}
                                    <Button type="button" variant="outline" size="sm" onClick={addPort}>
                                        <Plus className="h-4 w-4 mr-1" />
                                        ポートを追加
                                    </Button>
                                </div>
                            </div>
                        </div>

                        <div className="pt-4">
                            <Button type="submit" disabled={loading} className="w-full">
                                {loading ? '登録中...' : sourceMaterialId ? '登録して紐付ける' : '登録する'}
                            </Button>
                        </div>
                    </form>
                </div>
            </main>
        </div>
    );
}
