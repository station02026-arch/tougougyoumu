'use client';

import { useState, useEffect } from 'react';
import { createClient } from '@/lib/supabase/client';
import { useRouter, useParams } from 'next/navigation';
import { Button } from '@/components/ui/button';
import { Header } from '@/components/layout/header';
import { ChevronLeft, Trash2, Plus } from 'lucide-react';
import Link from 'next/link';
import { deleteDrawingFamily, updateDrawingFamily } from '../../actions';
import { DrawingMenuGroup } from '../../../drawing-menu-groups/actions';
import { ShapeEditor } from '@/components/drawing/shape-editor';

export function EditDrawingMasterContent({ menuGroups }: { menuGroups: DrawingMenuGroup[] }) {
    const router = useRouter();
    const params = useParams();
    const id = params.id as string; // This is FAMILY ID now

    const [loading, setLoading] = useState(false);
    const [fetchError, setFetchError] = useState<string | null>(null);
    const [error, setError] = useState<string | null>(null);

    // Family States
    const [name, setName] = useState('');
    const [category, setCategory] = useState('');
    const [shapeType, setShapeType] = useState('');
    const [menuGroupId, setMenuGroupId] = useState<string>('');
    const [displayName, setDisplayName] = useState(''); // New: Button Label

    // Default Master State (Active)
    const [defaultMasterId, setDefaultMasterId] = useState<number | null>(null);
    const [shapeData, setShapeData] = useState(''); // JSON string for textarea
    const [connectionRules, setConnectionRules] = useState<any>({ ports: [] });

    // Port Management (for Default Master)
    const addPort = () => {
        setConnectionRules({
            ...connectionRules,
            ports: [...(connectionRules.ports || []), { name: '', type: '', size: '', gender: '' }]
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

    useEffect(() => {
        const fetchFamilyAndMasters = async () => {
            if (!id) return;
            const supabase = createClient();

            // Fetch Family
            const { data: family, error: familyError } = await supabase
                .from('drawing_families')
                .select('*')
                .eq('id', id)
                .single();

            if (familyError) {
                setFetchError('データの取得に失敗しました (Family): ' + familyError.message);
                return;
            }

            if (family) {
                setName(family.name || '');
                setCategory(family.category || '');
                setShapeType(family.shape_type || '');
                setMenuGroupId(family.menu_group_id ? String(family.menu_group_id) : '');

                // Fetch Masters (Variants)
                const { data: masters, error: mastersError } = await supabase
                    .from('drawing_masters')
                    .select('*')
                    .eq('drawing_family_id', id);

                if (masters) {
                    // Look for Default Master (size is null)
                    // If multiple nulls (shouldn't happen), take first
                    // If no nulls, verify migration - logic assumes one exists.
                    const def = masters.find(m => m.size === null) || masters[0];

                    if (def) {
                        setDefaultMasterId(def.id);
                        setShapeData(JSON.stringify(def.shape_data || {}, null, 2));
                        setConnectionRules(def.connection_rules || { ports: [] });
                        setDisplayName(def.display_name || ''); // Fetch display_name
                    }
                }
            }
        };

        fetchFamilyAndMasters();
    }, [id]);

    const handleSubmit = async (e: React.FormEvent<HTMLFormElement>) => {
        e.preventDefault();
        setLoading(true);
        setError(null);

        if (!name || !shapeType) {
            setError('必須項目を入力してください');
            setLoading(false);
            return;
        }

        let parsedShapeData = {};
        try {
            if (shapeData) parsedShapeData = JSON.parse(shapeData);
        } catch (e) {
            console.error(e);
            setError('JSON形式が正しくありません (形状データ)');
            setLoading(false);
            return;
        }



        // Call Server Action
        const result = await updateDrawingFamily(Number(id), {
            name,
            category,
            shape_type: shapeType,
            menu_group_id: menuGroupId ? parseInt(menuGroupId) : null,
            display_name: displayName,
            shape_data: parsedShapeData,
            connection_rules: connectionRules,
        });

        if (!result.success) {
            setError(result.error || '更新に失敗しました');
            setLoading(false);
            return;
        }

        router.push('/drawing-masters'); // Back to list
        router.refresh();
    };

    if (fetchError) {
        return (
            <div className="flex min-h-screen items-center justify-center text-destructive">
                {fetchError}
            </div>
        );
    }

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
                    <div className="flex items-center">
                        <h1 className="text-3xl font-bold tracking-tight mr-4">作図マスタ編集 (Family)</h1>
                        <Button
                            variant="destructive"
                            size="icon"
                            onClick={async () => {
                                if (!confirm('本当に削除しますか？\nこの操作は取り消せません。')) return;

                                const result = await deleteDrawingFamily(Number(id));

                                if (!result.success) {
                                    alert(result.error || '削除に失敗しました');
                                } else {
                                    router.push('/drawing-masters');
                                    router.refresh();
                                }
                            }}
                        >
                            <Trash2 className="w-4 h-4" />
                        </Button>
                    </div>
                </div>

                <div className="max-w-5xl border rounded-lg p-8 bg-white text-gray-900 shadow-sm">
                    {error && (
                        <div className="mb-4 p-4 bg-red-50 text-red-600 rounded-md">
                            {error}
                        </div>
                    )}

                    <form onSubmit={handleSubmit} className="space-y-6">
                        <div className="space-y-4 border-b pb-4">
                            <h2 className="text-lg font-semibold">基本情報</h2>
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
                                <label htmlFor="name" className="text-sm font-medium leading-none">
                                    名称 (Family Name)
                                </label>
                                <input
                                    id="name"
                                    name="name"
                                    type="text"
                                    value={name}
                                    onChange={(e) => setName(e.target.value)}
                                    className="flex h-10 w-full rounded-md border border-input bg-background px-3 py-2 text-sm ring-offset-background placeholder:text-muted-foreground focus:outline-none focus:ring-2 focus:ring-ring focus:ring-offset-2 disabled:cursor-not-allowed disabled:opacity-50"
                                />
                            </div>
                            <div className="space-y-2">
                                <label htmlFor="displayName" className="text-sm font-medium leading-none">
                                    ボタン表示名 (Button Label) - アプリ用
                                </label>
                                <input
                                    id="displayName"
                                    name="displayName"
                                    type="text"
                                    value={displayName}
                                    onChange={(e) => setDisplayName(e.target.value)}
                                    placeholder="例: オス, メス, M"
                                    className="flex h-10 w-full rounded-md border border-input bg-background px-3 py-2 text-sm ring-offset-background placeholder:text-muted-foreground focus:outline-none focus:ring-2 focus:ring-ring focus:ring-offset-2 disabled:cursor-not-allowed disabled:opacity-50"
                                />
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
                            </div>
                        </div>

                        <div className="space-y-4">
                            <h2 className="text-lg font-semibold">デフォルト形状データ (全サイズ共通)</h2>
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

                            <div className="space-y-4 border p-4 rounded-md">
                                <div className="flex items-center justify-between">
                                    <label className="text-sm font-medium leading-none">
                                        接続ルール (Connection Rules - Ports)
                                    </label>
                                </div>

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
                                                <label className="text-xs">Gender</label>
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
                                {loading ? '更新中...' : '更新する'}
                            </Button>
                        </div>
                    </form>
                </div>
            </main>
        </div>
    );
}
