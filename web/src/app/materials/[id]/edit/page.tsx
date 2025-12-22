'use client';

import { useState, useEffect, use } from 'react';
import { createClient } from '@/lib/supabase/client';
import { useRouter } from 'next/navigation';
import { Button } from '@/components/ui/button';
import { Header } from '@/components/layout/header';
import { ChevronLeft, Trash2, Plus } from 'lucide-react';
import { deleteMaterial } from '../../actions';
import Link from 'next/link';

export default function EditMaterialPage({
    params,
}: {
    params: Promise<{ id: string }>;
}) {
    const router = useRouter();
    // Unwrap params using React.use()
    const { id: materialId } = use(params);

    const [loading, setLoading] = useState(false);
    const [fetching, setFetching] = useState(true);
    const [error, setError] = useState<string | null>(null);
    const [drawingMasters, setDrawingMasters] = useState<any[]>([]);

    // Form States
    const [category, setCategory] = useState('');
    const [size, setSize] = useState('');
    const [name, setName] = useState(''); // Name is editable but auto-generatable
    const [shapeType, setShapeType] = useState(''); // Helper for generating names
    const [unitPrice, setUnitPrice] = useState<number>(0);
    const [unit, setUnit] = useState<string>(''); // Unit state
    const [connectionType, setConnectionType] = useState('');
    const [drawingMasterId, setDrawingMasterId] = useState('');
    // Port Management (Removed - Moved to Drawing Master)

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

    // Fetch initial data
    useEffect(() => {
        const fetchData = async () => {
            const supabase = createClient();

            // 1. Fetch Material
            const { data: material, error: matError } = await supabase
                .from('materials')
                .select('*')
                .eq('id', materialId)
                .single();

            if (matError) {
                setError('材料情報の取得に失敗しました');
                setFetching(false);
                return;
            }

            if (material) {
                setCategory(material.category);
                setSize(material.size);
                setName(material.name);
                setUnitPrice(material.unit_price);
                setUnit(material.unit || '');
                setConnectionType(material.connection_type || '');
                setDrawingMasterId(material.drawing_master_id?.toString() || '');
            }

            // 2. Fetch Drawing Masters
            const { data: masters } = await supabase
                .from('drawing_masters')
                .select('id, name')
                .order('name');

            if (masters) setDrawingMasters(masters);

            setFetching(false);
        };

        fetchData();
    }, [materialId]);

    // Auto-generate name effect - ONLY if user interacts with shapeType logic
    // We don't want to overwrite existing names unless requested.
    // However, user asked for "conformance". 
    // Let's allow updating the name if ShapeType is selected.
    useEffect(() => {
        const shapeLabel = shapeTypeLabels[shapeType] || '';
        if (category && shapeLabel && size) {
            setName(`${category} ${shapeLabel} ${size}`);
        }
    }, [category, size, shapeType]);


    const handleSubmit = async (e: React.FormEvent<HTMLFormElement>) => {
        e.preventDefault();
        setLoading(true);
        setError(null);

        const supabase = createClient();
        const payload: any = {
            category,
            name, // Use state name
            size,
            unit_price: unitPrice,
            unit,
            connection_type: connectionType
        };

        if (drawingMasterId) {
            payload.drawing_master_id = parseInt(drawingMasterId);
        } else {
            payload.drawing_master_id = null;
        }

        const { error: updateError } = await supabase
            .from('materials')
            .update(payload)
            .eq('id', materialId);

        if (updateError) {
            setError(updateError.message);
            setLoading(false);
        } else {
            router.push('/materials');
            router.refresh();
        }
    };

    if (fetching) return <div className="p-8">読み込み中...</div>;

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
                    <h1 className="text-3xl font-bold tracking-tight">材料編集</h1>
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
                                    サイズ・規格 (Size)
                                </label>
                                <input
                                    id="size"
                                    name="size"
                                    type="text"
                                    value={size}
                                    onChange={(e) => setSize(e.target.value)}
                                    className="flex h-10 w-full rounded-md border border-input bg-background px-3 py-2 text-sm ring-offset-background"
                                />
                            </div>
                        </div>

                        <div className="space-y-2">
                            <label htmlFor="shape_type_dummy" className="text-sm font-medium leading-none">
                                形状 (名称更新用: 任意)
                            </label>
                            <select
                                id="shape_type_dummy"
                                value={shapeType}
                                onChange={(e) => setShapeType(e.target.value)}
                                className="flex h-10 w-full rounded-md border border-input bg-background px-3 py-2 text-sm ring-offset-background placeholder:text-muted-foreground focus:outline-none focus:ring-2 focus:ring-ring focus:ring-offset-2 disabled:cursor-not-allowed disabled:opacity-50"
                            >
                                <option value="">(変更しない)</option>
                                {Object.entries(shapeTypeLabels).map(([key, label]) => (
                                    <option key={key} value={key}>{label} ({key})</option>
                                ))}
                            </select>
                            <p className="text-xs text-muted-foreground">
                                ※ここを選択すると、品名が「種類 + 形状 + サイズ」で上書きされます。
                            </p>
                        </div>

                        <div className="space-y-2">
                            <label htmlFor="name" className="text-sm font-medium leading-none">
                                品名 (Name)
                            </label>
                            <input
                                id="name"
                                name="name"
                                type="text"
                                value={name}
                                onChange={(e) => setName(e.target.value)}
                                required
                                className="flex h-10 w-full rounded-md border border-input bg-background px-3 py-2 text-sm ring-offset-background"
                            />
                        </div>

                        <div className="space-y-2">
                            <label htmlFor="drawing_master_id" className="text-sm font-medium leading-none">
                                作図マスタ (任意)
                            </label>
                            <select
                                id="drawing_master_id"
                                name="drawing_master_id"
                                value={drawingMasterId}
                                onChange={(e) => setDrawingMasterId(e.target.value)}
                                className="flex h-10 w-full rounded-md border border-input bg-background px-3 py-2 text-sm ring-offset-background"
                            >
                                <option value="">選択なし</option>
                                {drawingMasters.map((master) => (
                                    <option key={master.id} value={master.id}>
                                        {master.name}
                                    </option>
                                ))}
                            </select>
                        </div>

                        <div className="space-y-2">
                            <label htmlFor="unit_price" className="text-sm font-medium leading-none">
                                単価 (円)
                            </label>
                            <input
                                id="unit_price"
                                name="unit_price"
                                type="number"
                                min="0"
                                value={unitPrice}
                                onChange={(e) => setUnitPrice(parseInt(e.target.value))}
                                required
                                className="flex h-10 w-full rounded-md border border-input bg-background px-3 py-2 text-sm ring-offset-background"
                            />
                        </div>

                        <div className="space-y-2">
                            <label htmlFor="unit" className="text-sm font-medium leading-none">
                                単位 (任意)
                            </label>
                            <input
                                id="unit"
                                name="unit"
                                type="text"
                                value={unit}
                                onChange={(e) => setUnit(e.target.value)}
                                placeholder="例: m, 本, 個, w"
                                className="flex h-10 w-full rounded-md border border-input bg-background px-3 py-2 text-sm ring-offset-background"
                            />
                        </div>

                        <div className="space-y-2">
                            <label htmlFor="connection_type" className="text-sm font-medium leading-none">
                                接続タイプ (任意)
                            </label>
                            <input
                                id="connection_type"
                                name="connection_type"
                                type="text"
                                value={connectionType}
                                onChange={(e) => setConnectionType(e.target.value)}
                                placeholder="例: Male, Female"
                                className="flex h-10 w-full rounded-md border border-input bg-background px-3 py-2 text-sm ring-offset-background"
                            />
                        </div>

                        <div className="pt-4 flex gap-4">
                            <Button type="button" variant="destructive" disabled={loading} onClick={async () => {
                                if (!window.confirm('本当に削除しますか？この操作は取り消せません。')) return;

                                setLoading(true);
                                const result = await deleteMaterial(Number(materialId));

                                if (!result.success) {
                                    setError(result.error || '削除に失敗しました');
                                    setLoading(false);
                                } else {
                                    // Navigate away after successful deletion
                                    router.push('/materials');
                                    router.refresh();
                                }
                            }}>
                                <Trash2 className="w-4 h-4 mr-2" />
                                削除する
                            </Button>
                            <Button type="submit" disabled={loading} className="flex-1">
                                {loading ? '更新中...' : '更新する'}
                            </Button>
                        </div>
                    </form>
                </div>
            </main>
        </div>
    );
}
