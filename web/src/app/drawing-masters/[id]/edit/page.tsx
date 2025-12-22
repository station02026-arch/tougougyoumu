'use client';

import { useState, useEffect, Suspense } from 'react';
import { createClient } from '@/lib/supabase/client';
import { useRouter, useParams } from 'next/navigation';
import { Button } from '@/components/ui/button';
import { Header } from '@/components/layout/header';
import { ChevronLeft, Trash2, Plus } from 'lucide-react';
import Link from 'next/link';
import { deleteDrawingMaster } from '../../actions';

function EditDrawingMasterContent() {
    const router = useRouter();
    const params = useParams();
    const id = params.id as string;

    const [loading, setLoading] = useState(false);
    const [fetchError, setFetchError] = useState<string | null>(null);
    const [error, setError] = useState<string | null>(null);

    // Form States
    const [name, setName] = useState('');
    const [category, setCategory] = useState('');
    const [size, setSize] = useState('');
    const [shapeType, setShapeType] = useState('');
    const [shapeData, setShapeData] = useState(''); // JSON string for textarea

    // Connection Rules State
    const [connectionRules, setConnectionRules] = useState<any>({ ports: [] });

    // Port Management
    const addPort = () => {
        setConnectionRules({
            ...connectionRules,
            ports: [...(connectionRules.ports || []), { name: '', type: '', size: size || '', gender: '' }]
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
        'valve': '逆止付',
        'eras_male': 'エラス(オス)',
        'eras_female': 'エラス(メス)',
        'eras_meter': 'エラス(メーター)',
        'other': 'その他',
    };

    useEffect(() => {
        const fetchMaster = async () => {
            if (!id) return;
            const supabase = createClient();
            const { data, error } = await supabase
                .from('drawing_masters')
                .select('*')
                .eq('id', id)
                .single();

            if (error) {
                setFetchError('データの取得に失敗しました: ' + error.message);
                return;
            }

            if (data) {
                setName(data.name || '');
                setCategory(data.category || '');
                setSize(data.size || '');
                setShapeType(data.shape_type || '');
                setShapeData(JSON.stringify(data.shape_data || {}, null, 2));
                setConnectionRules(data.connection_rules || { ports: [] });
            }
        };

        fetchMaster();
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
            setError('JSON形式が正しくありません (形状データ)');
            setLoading(false);
            return;
        }

        const supabase = createClient();

        const { error: updateError } = await supabase
            .from('drawing_masters')
            .update({
                name,
                category,
                size,
                shape_type: shapeType,
                shape_data: parsedShapeData,
                connection_rules: connectionRules,
            })
            .eq('id', id);

        if (updateError) {
            setError(updateError.message);
            setLoading(false);
            return;
        }

        router.push('/materials'); // Or drawing-masters list, but user likely came from materials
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
                        href="/materials"
                        className="inline-flex items-center text-sm text-gray-500 hover:text-gray-900 mb-4"
                    >
                        <ChevronLeft className="w-4 h-4 mr-1" />
                        一覧に戻る
                    </Link>
                    <div className="flex items-center">
                        <h1 className="text-3xl font-bold tracking-tight mr-4">作図マスタ編集</h1>
                        <Button
                            variant="destructive"
                            size="icon"
                            onClick={async () => {
                                if (!confirm('本当に削除しますか？\nこの操作は取り消せません。')) return;

                                const result = await deleteDrawingMaster(Number(id));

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

                <div className="max-w-2xl border rounded-lg p-8 bg-card text-card-foreground">
                    {error && (
                        <div className="mb-4 p-4 bg-destructive/10 text-destructive rounded-md">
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
                                    className="flex h-10 w-full rounded-md border border-input bg-background px-3 py-2 text-sm ring-offset-background placeholder:text-muted-foreground focus:outline-none focus:ring-2 focus:ring-ring focus:ring-offset-2 disabled:cursor-not-allowed disabled:opacity-50"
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
                                <label htmlFor="size" className="text-sm font-medium leading-none">
                                    口径 (Size)
                                </label>
                                <input
                                    id="size"
                                    name="size"
                                    type="text"
                                    value={size}
                                    onChange={(e) => setSize(e.target.value)}
                                    placeholder="例: φ13"
                                    className="flex h-10 w-full rounded-md border border-input bg-background px-3 py-2 text-sm ring-offset-background"
                                />
                            </div>
                        </div>

                        <div className="space-y-2">
                            <label htmlFor="shape_type" className="text-sm font-medium leading-none peer-disabled:cursor-not-allowed peer-disabled:opacity-70">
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

                        <div className="space-y-2">
                            <label htmlFor="name" className="text-sm font-medium leading-none peer-disabled:cursor-not-allowed peer-disabled:opacity-70">
                                名称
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
                            <label htmlFor="shape_data" className="text-sm font-medium leading-none peer-disabled:cursor-not-allowed peer-disabled:opacity-70">
                                形状データ (JSON)
                            </label>
                            <textarea
                                id="shape_data"
                                name="shape_data"
                                value={shapeData}
                                onChange={(e) => setShapeData(e.target.value)}
                                rows={5}
                                placeholder='{"type": "path", "d": "M..."}'
                                className="flex min-h-[80px] w-full rounded-md border border-input bg-background px-3 py-2 text-sm ring-offset-background placeholder:text-muted-foreground focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring focus-visible:ring-offset-2 disabled:cursor-not-allowed disabled:opacity-50"
                            />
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
                                        <div className="w-24">
                                            <label className="text-xs">Size</label>
                                            <input
                                                value={port.size}
                                                onChange={(e) => updatePort(index, 'size', e.target.value)}
                                                className="flex h-9 w-full rounded-md border border-input bg-background px-3 py-1 text-sm"
                                                placeholder={size || '13'}
                                            />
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

export default function EditDrawingMasterPage() {
    return (
        <Suspense fallback={<div>Loading...</div>}>
            <EditDrawingMasterContent />
        </Suspense>
    );
}
