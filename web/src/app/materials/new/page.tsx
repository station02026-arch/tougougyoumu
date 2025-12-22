'use client';

import { useState, useEffect } from 'react';
import { createClient } from '@/lib/supabase/client';
import { useRouter } from 'next/navigation';
import { Button } from '@/components/ui/button';
import { Header } from '@/components/layout/header';
import { ChevronLeft } from 'lucide-react';
import Link from 'next/link';

export default function NewMaterialPage() {
    const router = useRouter();
    const [loading, setLoading] = useState(false);
    const [error, setError] = useState<string | null>(null);
    const [drawingMasters, setDrawingMasters] = useState<any[]>([]);

    useEffect(() => {
        const fetchMasters = async () => {
            const supabase = createClient();
            const { data } = await supabase.from('drawing_masters').select('id, name').order('name');
            if (data) setDrawingMasters(data);
        };
        fetchMasters();
    }, []);

    const [category, setCategory] = useState('');
    const [size, setSize] = useState('');
    const [shapeType, setShapeType] = useState('');
    const [generatedName, setGeneratedName] = useState('');
    const [unit, setUnit] = useState('');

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

    // Auto-generate name effect
    useEffect(() => {
        const shapeLabel = shapeTypeLabels[shapeType] || '';
        if (category && shapeLabel && size) {
            setGeneratedName(`${category} ${shapeLabel} ${size}`);
        } else {
            // Fallback: join parts
            const parts = [category, shapeLabel, size].filter(Boolean);
            setGeneratedName(parts.join(' '));
        }
    }, [category, size, shapeType]);

    const handleSubmit = async (e: React.FormEvent<HTMLFormElement>) => {
        e.preventDefault();
        setLoading(true);
        setError(null);

        const formData = new FormData(e.currentTarget);
        // category, size, name are controlled by state/generatedName, but FormData gets input values
        // We can trust FormData or state. Let's use FormData for submission but ensure inputs have proper names.

        const categoryVal = formData.get('category') as string;
        const nameVal = formData.get('name') as string;
        const sizeVal = formData.get('size') as string;
        const unitPrice = parseInt(formData.get('unit_price') as string);
        const drawingMasterId = formData.get('drawing_master_id') as string;

        if (!categoryVal || !nameVal || !sizeVal || isNaN(unitPrice)) {
            setError('すべての項目を入力してください');
            setLoading(false);
            return;
        }

        const supabase = createClient();
        const payload: any = {
            category: categoryVal,
            name: nameVal,
            size: sizeVal,
            unit_price: unitPrice,
        };

        if (drawingMasterId) {
            payload.drawing_master_id = parseInt(drawingMasterId);
        }

        if (unit) {
            payload.unit = unit;
        }

        const { error: insertError } = await supabase
            .from('materials')
            .insert(payload);

        if (insertError) {
            setError(insertError.message);
            setLoading(false);
        } else {
            router.push('/materials');
            router.refresh();
        }
    };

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
                    <h1 className="text-3xl font-bold tracking-tight">新規材料登録</h1>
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
                                    placeholder="例: φ13"
                                    className="flex h-10 w-full rounded-md border border-input bg-background px-3 py-2 text-sm ring-offset-background"
                                />
                            </div>
                        </div>

                        <div className="space-y-2">
                            <label htmlFor="shape_type_dummy" className="text-sm font-medium leading-none peer-disabled:cursor-not-allowed peer-disabled:opacity-70">
                                形状 (マスタ名生成用)
                            </label>
                            <select
                                id="shape_type_dummy"
                                value={shapeType}
                                onChange={(e) => setShapeType(e.target.value)}
                                className="flex h-10 w-full rounded-md border border-input bg-background px-3 py-2 text-sm ring-offset-background placeholder:text-muted-foreground focus:outline-none focus:ring-2 focus:ring-ring focus:ring-offset-2 disabled:cursor-not-allowed disabled:opacity-50"
                            >
                                <option value="">選択してください</option>
                                {Object.entries(shapeTypeLabels).map(([key, label]) => (
                                    <option key={key} value={key}>{label} ({key})</option>
                                ))}
                            </select>
                            <p className="text-xs text-muted-foreground">
                                ※この項目はDBには保存されず、品名の自動生成に使用されます。
                            </p>
                        </div>

                        <div className="space-y-2">
                            <label htmlFor="name" className="text-sm font-medium leading-none peer-disabled:cursor-not-allowed peer-disabled:opacity-70">
                                品名 (自動生成)
                            </label>
                            <input
                                id="name"
                                name="name"
                                type="text"
                                value={generatedName}
                                readOnly
                                className="flex h-10 w-full rounded-md border border-input bg-gray-100 px-3 py-2 text-sm ring-offset-background text-muted-foreground"
                            />
                        </div>

                        <div className="space-y-2">
                            <label htmlFor="drawing_master_id" className="text-sm font-medium leading-none peer-disabled:cursor-not-allowed peer-disabled:opacity-70">
                                作図マスタ (任意)
                            </label>
                            <select
                                id="drawing_master_id"
                                name="drawing_master_id"
                                className="flex h-10 w-full rounded-md border border-input bg-background px-3 py-2 text-sm ring-offset-background placeholder:text-muted-foreground focus:outline-none focus:ring-2 focus:ring-ring focus:ring-offset-2 disabled:cursor-not-allowed disabled:opacity-50"
                            >
                                <option value="">選択なし</option>
                                {drawingMasters.map((master) => (
                                    <option key={master.id} value={master.id}>
                                        {master.name}
                                    </option>
                                ))}
                            </select>
                            <p className="text-xs text-muted-foreground">
                                作図時の形状データを指定します。未設定の場合はデフォルト形状が使用されます。
                            </p>
                        </div>

                        <div className="space-y-2">
                            <label htmlFor="unit_price" className="text-sm font-medium leading-none peer-disabled:cursor-not-allowed peer-disabled:opacity-70">
                                単価 (円)
                            </label>
                            <input
                                id="unit_price"
                                name="unit_price"
                                type="number"
                                min="0"
                                placeholder="0"
                                required
                                className="flex h-10 w-full rounded-md border border-input bg-background px-3 py-2 text-sm ring-offset-background file:border-0 file:bg-transparent file:text-sm file:font-medium placeholder:text-muted-foreground focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring focus-visible:ring-offset-2 disabled:cursor-not-allowed disabled:opacity-50"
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

                        <div className="pt-4">
                            <Button type="submit" disabled={loading} className="w-full">
                                {loading ? '登録中...' : '登録する'}
                            </Button>
                        </div>
                    </form>
                </div>
            </main>
        </div>
    );
}
