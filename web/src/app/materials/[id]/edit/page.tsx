'use client';

import { useState, useEffect, use } from 'react';
import { createClient } from '@/lib/supabase/client';
import { useRouter } from 'next/navigation';
import { Button } from '@/components/ui/button';
import { Header } from '@/components/layout/header';
import { ChevronLeft, Trash2, Plus, Save } from 'lucide-react';
import Link from 'next/link';

import { deleteProductModel, updateProductModel } from '../../actions';

export default function EditProductModelPage({
    params,
}: {
    params: Promise<{ id: string }>;
}) {
    const router = useRouter();
    // Unwrap params using React.use()
    const { id: modelId } = use(params);

    const [loading, setLoading] = useState(false);
    const [fetching, setFetching] = useState(true);
    const [error, setError] = useState<string | null>(null);
    const [drawingFamilies, setDrawingFamilies] = useState<any[]>([]);
    const [drawingMasters, setDrawingMasters] = useState<any[]>([]);

    // Model State
    const [category, setCategory] = useState('');
    const [name, setName] = useState('');
    const [drawingFamilyId, setDrawingFamilyId] = useState('');

    // Variants State
    interface Variant {
        id?: number; // Optional for new items
        size: string;
        unit_price: number;
        drawing_master_id?: number | null;
        isDeleted?: boolean;
    }
    const [variants, setVariants] = useState<Variant[]>([]);

    // Fetch initial data
    useEffect(() => {
        const fetchData = async () => {
            const supabase = createClient();

            // 1. Fetch Model with Variants
            const { data: model, error: modelError } = await supabase
                .from('product_models')
                .select('*, materials(*)') // Fetch linked materials
                .eq('id', modelId)
                .single();

            if (modelError) {
                console.error(modelError);
                setError('製品モデルの取得に失敗しました');
                setFetching(false);
                return;
            }

            if (model) {
                setCategory(model.category);
                setName(model.name);
                // Use family ID
                setDrawingFamilyId(model.drawing_family_id?.toString() || '');

                // Map materials to variants
                setVariants(model.materials.map((m: any) => ({
                    id: m.id,
                    size: m.size || '',
                    unit_price: m.unit_price || 0,
                    drawing_master_id: m.drawing_master_id
                })));
            }

            // 2. Fetch Drawing Families and Masters
            const { data: families } = await supabase
                .from('drawing_families')
                .select('id, name, shape_type')
                .order('name');

            if (families) setDrawingFamilies(families);

            const { data: masters } = await supabase.from('drawing_masters').select('id, name').order('name');
            if (masters) setDrawingMasters(masters);

            setFetching(false);
        };

        fetchData();
    }, [modelId]);

    const handleAddVariant = () => {
        setVariants([...variants, { size: '', unit_price: 0, drawing_master_id: null }]);
    };

    const handleUpdateVariant = (index: number, field: keyof Variant, value: any) => {
        const newVariants = [...variants];
        newVariants[index] = { ...newVariants[index], [field]: value };
        setVariants(newVariants);
    };

    const handleRemoveVariant = (index: number) => {
        const newVariants = [...variants];
        if (newVariants[index].id) {
            // Mark for deletion if it exists in DB
            newVariants[index].isDeleted = true;
        } else {
            // Remove directly if it's new
            newVariants.splice(index, 1);
        }
        setVariants(newVariants);
    };

    const handleSubmit = async (e: React.FormEvent<HTMLFormElement>) => {
        e.preventDefault();
        setLoading(true);
        setError(null);

        // Prepare Input
        const input = {
            category,
            name,
            drawing_family_id: drawingFamilyId || null, // Pass string ID
            variants: variants.map(v => ({
                id: v.id,
                size: v.size,
                unit_price: v.unit_price,
                drawing_master_id: v.drawing_master_id,
                isDeleted: v.isDeleted
            }))
        };

        try {
            const result = await updateProductModel(modelId, input); // Pass string ID

            if (!result.success) {
                setError(result.error || '更新に失敗しました');
                setLoading(false);
                return;
            }

            router.push('/materials');
            router.refresh();
        } catch (e: any) {
            setError('システムエラー: ' + e.message);
            setLoading(false);
        }
    };

    if (fetching) return <div className="p-8">読み込み中...</div>;

    return (
        <div className="flex min-h-screen flex-col">
            <Header />
            <main className="flex-1 container py-8">
                <div className="mb-6">
                    <div className="flex items-center justify-between mb-4">
                        <Link
                            href="/materials"
                            className="inline-flex items-center text-sm text-gray-500 hover:text-gray-900"
                        >
                            <ChevronLeft className="w-4 h-4 mr-1" />
                            一覧に戻る
                        </Link>
                        <Button
                            variant="destructive"
                            size="sm"
                            onClick={async () => {
                                if (!confirm('この製品モデルとすべてのバリエーションを削除しますか？\nこの操作は取り消せません。')) return;

                                const result = await deleteProductModel(modelId);
                                if (!result.success) {
                                    alert('削除に失敗しました: ' + result.error);
                                } else {
                                    router.push('/materials');
                                    router.refresh();
                                }
                            }}
                        >
                            <Trash2 className="w-4 h-4 mr-2" />
                            モデル削除
                        </Button>
                    </div>
                    <h1 className="text-3xl font-bold tracking-tight">製品モデル編集 (Product Model)</h1>
                </div>

                <div className="max-w-4xl border rounded-lg p-8 bg-card text-card-foreground">
                    {error && (
                        <div className="mb-4 p-4 bg-destructive/10 text-destructive rounded-md">
                            {error}
                        </div>
                    )}

                    <form onSubmit={handleSubmit} className="space-y-8">
                        {/* Parent Model Section */}
                        <div className="grid grid-cols-2 gap-6 p-4 bg-gray-50 rounded-md border">
                            <h2 className="col-span-2 text-lg font-semibold mb-2">共通情報</h2>
                            <div className="space-y-2">
                                <label htmlFor="category" className="text-sm font-medium leading-none">
                                    種類 (Category)
                                </label>
                                <select
                                    id="category"
                                    value={category}
                                    onChange={(e) => setCategory(e.target.value)}
                                    className="flex h-10 w-full rounded-md border border-input bg-background px-3 py-2 text-sm"
                                    required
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
                                <label htmlFor="name" className="text-sm font-medium leading-none">
                                    品名 (Model Name)
                                </label>
                                <input
                                    id="name"
                                    type="text"
                                    value={name}
                                    onChange={(e) => setName(e.target.value)}
                                    className="flex h-10 w-full rounded-md border border-input bg-background px-3 py-2 text-sm"
                                    required
                                />
                            </div>
                            <div className="col-span-2 space-y-2">
                                <label htmlFor="drawing_family" className="text-sm font-medium leading-none">
                                    作図マスタ (Drawing Family)
                                </label>
                                <select
                                    id="drawing_family"
                                    value={drawingFamilyId}
                                    onChange={(e) => setDrawingFamilyId(e.target.value)}
                                    className="flex h-10 w-full rounded-md border border-input bg-background px-3 py-2 text-sm"
                                >
                                    <option value="">設定なし (標準描画)</option>
                                    {drawingFamilies.map((fam) => (
                                        <option key={fam.id} value={fam.id}>
                                            {fam.name} ({fam.shape_type})
                                        </option>
                                    ))}
                                </select>
                                <p className="text-xs text-muted-foreground">
                                    ※ 選択すると、この系列の作図データが使用されます。(サイズ一致または共通データ)
                                </p>
                            </div>
                        </div>

                        {/* Variants Section */}
                        <div className="space-y-4">
                            <div className="flex items-center justify-between">
                                <h2 className="text-lg font-semibold">バリエーション (Variants)</h2>
                                <Button type="button" variant="outline" size="sm" onClick={handleAddVariant}>
                                    <Plus className="w-4 h-4 mr-2" />
                                    サイズを追加
                                </Button>
                            </div>

                            <div className="border rounded-md divide-y">
                                <div className="grid grid-cols-12 gap-4 p-3 bg-gray-100 text-sm font-medium">
                                    <div className="col-span-3">サイズ・規格 (Size)</div>
                                    <div className="col-span-3">単価 (Price)</div>
                                    <div className="col-span-4">個別作図 (Drawing Override)</div>
                                    <div className="col-span-2 text-center">削除</div>
                                </div>

                                {variants.map((variant, index) => {
                                    if (variant.isDeleted) return null; // Hide deleted
                                    return (
                                        <div key={index} className="grid grid-cols-12 gap-4 p-3 items-center">
                                            <div className="col-span-3">
                                                <input
                                                    type="text"
                                                    value={variant.size}
                                                    onChange={(e) => handleUpdateVariant(index, 'size', e.target.value)}
                                                    className="flex h-9 w-full rounded-md border border-input bg-background px-3 py-1 text-sm"
                                                    placeholder="例: Φ13"
                                                />
                                            </div>
                                            <div className="col-span-3">
                                                <input
                                                    type="number"
                                                    value={variant.unit_price}
                                                    onChange={(e) => handleUpdateVariant(index, 'unit_price', parseInt(e.target.value))}
                                                    className="flex h-9 w-full rounded-md border border-input bg-background px-3 py-1 text-sm"
                                                    placeholder="0"
                                                />
                                            </div>
                                            <div className="col-span-4">
                                                <select
                                                    value={variant.drawing_master_id || ''}
                                                    onChange={(e) => handleUpdateVariant(index, 'drawing_master_id', e.target.value ? parseInt(e.target.value) : null)}
                                                    className="flex h-9 w-full rounded-md border border-input bg-background px-3 py-1 text-sm"
                                                >
                                                    <option value="">（モデル設定に従う）</option>
                                                    {drawingMasters.map((dm) => (
                                                        <option key={dm.id} value={dm.id}>
                                                            {dm.name}
                                                        </option>
                                                    ))}
                                                </select>
                                            </div>
                                            <div className="col-span-2 flex justify-center">
                                                <Button
                                                    type="button"
                                                    variant="ghost"
                                                    size="icon"
                                                    onClick={() => handleRemoveVariant(index)}
                                                    className="text-red-500 hover:text-red-700 hover:bg-red-50"
                                                >
                                                    <Trash2 className="w-4 h-4" />
                                                </Button>
                                            </div>
                                        </div>
                                    );
                                })}

                                {variants.filter(v => !v.isDeleted).length === 0 && (
                                    <div className="p-8 text-center text-gray-500 text-sm">
                                        登録されたバリエーションはありません
                                    </div>
                                )}
                            </div>
                        </div>

                        <div className="pt-6 border-t flex justify-end">
                            <Button type="submit" disabled={loading} size="lg">
                                <Save className="w-4 h-4 mr-2" />
                                {loading ? '保存中...' : '変更を保存する'}
                            </Button>
                        </div>
                    </form>
                </div>
            </main>
        </div>
    );
}
