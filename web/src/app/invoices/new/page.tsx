'use client';

export const dynamic = 'force-dynamic';

import { useState, useEffect, Suspense } from 'react';
import { useRouter, useSearchParams } from 'next/navigation';
import { createClient } from '@/lib/supabase/client';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Trash2, Plus } from 'lucide-react';

type Project = {
    id: number;
    name: string;
    customers: {
        name: string;
    } | null;
};

type InvoiceItem = {
    item_name: string;
    quantity: number;
    unit_price: number;
    amount: number;
    source_type: 'material' | 'labor' | 'expense';
};

function NewInvoiceForm() {
    const router = useRouter();
    const searchParams = useSearchParams();
    const defaultProjectId = searchParams.get('projectId') || '';

    const supabase = createClient();
    const [projects, setProjects] = useState<Project[]>([]);
    const [selectedProjectId, setSelectedProjectId] = useState<string>(defaultProjectId);
    const [issueDate, setIssueDate] = useState<string>(new Date().toISOString().split('T')[0]);
    const [items, setItems] = useState<InvoiceItem[]>([
        { item_name: '', quantity: 1, unit_price: 0, amount: 0, source_type: 'labor' }
    ]);
    const [loading, setLoading] = useState(false);

    useEffect(() => {
        const fetchProjects = async () => {
            const { data } = await supabase
                .from('projects')
                .select('id, name, customers(name)')
                .order('created_at', { ascending: false });
            if (data) setProjects(data as any); // Cast to handle nested customer
        };
        fetchProjects();
    }, []);

    const handleItemChange = (index: number, field: keyof InvoiceItem, value: any) => {
        const newItems = [...items];
        // @ts-ignore
        newItems[index][field] = value;

        // Recalculate amount
        if (field === 'quantity' || field === 'unit_price') {
            newItems[index].amount = newItems[index].quantity * newItems[index].unit_price;
        }

        setItems(newItems);
    };

    const addItem = () => {
        setItems([...items, { item_name: '', quantity: 1, unit_price: 0, amount: 0, source_type: 'material' }]);
    };

    const removeItem = (index: number) => {
        setItems(items.filter((_, i) => i !== index));
    };

    const calculateTotal = () => {
        return items.reduce((sum, item) => sum + item.amount, 0);
    };

    const importFromDrawing = async () => {
        if (!selectedProjectId) return;
        setLoading(true);
        try {
            // 1. Fetch Drawing Data
            const { data: drawing, error: drawingError } = await supabase
                .from('drawings')
                .select('drawing_data')
                .eq('project_id', parseInt(selectedProjectId))
                .single();

            if (drawingError || !drawing) {
                alert('図面が見つかりませんでした');
                setLoading(false);
                return;
            }

            const elements = drawing.drawing_data as any[];
            if (!elements || elements.length === 0) {
                alert('図面データが空です');
                setLoading(false);
                return;
            }

            // 2. Aggregate Materials
            // Map<MaterialName, {count, unitPrice, name}>
            const materialMap = new Map<string, { count: number, price: number, name: string }>();

            // Fetch latest prices for these materials?
            // Ideally we'd scan materials table, but for MVP let's expect unit_price in drawing or fetch via material_id
            // For now, let's assume we need to fetch materials to get prices if not stored

            // Extract IDs
            const materialIds = elements
                .map(e => e.properties?.material_id)
                .filter(id => id);

            let priceMap: Record<number, number> = {};
            if (materialIds.length > 0) {
                const { data: materials } = await supabase
                    .from('materials')
                    .select('id, unit_price')
                    .in('id', materialIds);
                if (materials) {
                    materials.forEach(m => priceMap[m.id] = m.unit_price);
                }
            }

            elements.forEach((el) => {
                const name = el.properties?.name;
                const matId = el.properties?.material_id;

                if (name) {
                    const current = materialMap.get(name) || { count: 0, price: 0, name: name };
                    current.count += 1;
                    if (matId && priceMap[matId]) {
                        current.price = priceMap[matId];
                    }
                    materialMap.set(name, current);
                }
            });

            // 3. Convert to Invoice Items
            const newInvoiceItems: InvoiceItem[] = [];
            materialMap.forEach((val) => {
                newInvoiceItems.push({
                    item_name: val.name,
                    quantity: val.count,
                    unit_price: val.price,
                    amount: val.count * val.price,
                    source_type: 'material',
                });
            });

            // 4. Merge or Replace? Let's Append.
            // Filter out empty initial row if it exists
            const cleanCurrentItems = items.filter(i => i.item_name !== '');
            setItems([...cleanCurrentItems, ...newInvoiceItems]);

            alert(`${newInvoiceItems.length}件の材料を取り込みました`);

        } catch (e) {
            console.error(e);
            alert('取り込みに失敗しました');
        } finally {
            setLoading(false);
        }
    };

    const handleSubmit = async (e: React.FormEvent) => {
        e.preventDefault();
        if (!selectedProjectId) return alert('案件を選択してください');

        setLoading(true);
        try {
            // 1. Create Invoice
            const { data: invoice, error: invoiceError } = await supabase
                .from('invoices')
                .insert({
                    project_id: parseInt(selectedProjectId),
                    issue_date: issueDate,
                    status: 'draft',
                    total_amount: calculateTotal(),
                })
                .select()
                .single();

            if (invoiceError) throw invoiceError;

            // 2. Create Invoice Items
            const invoiceItems = items.map(item => ({
                invoice_id: invoice.id,
                item_name: item.item_name,
                quantity: item.quantity,
                unit_price: item.unit_price,
                amount: item.amount,
                source_type: item.source_type,
            }));

            const { error: itemsError } = await supabase
                .from('invoice_items')
                .insert(invoiceItems);

            if (itemsError) throw itemsError;

            router.push('/invoices');
        } catch (error) {
            console.error('Error creating invoice:', error);
            alert('作成に失敗しました');
        } finally {
            setLoading(false);
        }
    };

    return (
        <div className="container mx-auto py-8 max-w-4xl">
            <h1 className="text-2xl font-bold mb-6">請求書作成</h1>

            <form onSubmit={handleSubmit} className="space-y-8">
                <div className="bg-white p-6 rounded-lg shadow space-y-4">
                    <div className="grid grid-cols-2 gap-4">
                        <div>
                            <Label>案件選択</Label>
                            <select
                                className="w-full mt-1 border rounded p-2"
                                value={selectedProjectId}
                                onChange={(e) => setSelectedProjectId(e.target.value)}
                                required
                            >
                                <option value="">案件を選択してください</option>
                                {projects.map(p => (
                                    <option key={p.id} value={p.id}>
                                        {p.name} ({p.customers?.name || '得意先なし'})
                                    </option>
                                ))}
                            </select>
                            <Button
                                type="button"
                                variant="outline"
                                size="sm"
                                onClick={importFromDrawing}
                                disabled={!selectedProjectId || loading}
                                className="mt-2 text-xs"
                            >
                                図面から材料を取り込む
                            </Button>
                        </div>
                        <div>
                            <Label>発行予定日</Label>
                            <Input
                                type="date"
                                value={issueDate}
                                onChange={(e) => setIssueDate(e.target.value)}
                                required
                            />
                        </div>
                    </div>
                </div>

                <div className="bg-white p-6 rounded-lg shadow">
                    <div className="flex justify-between items-center mb-4">
                        <h2 className="text-lg font-semibold">明細</h2>
                        <Button type="button" variant="outline" size="sm" onClick={addItem}>
                            <Plus className="h-4 w-4 mr-1" />
                            行を追加
                        </Button>
                    </div>

                    <div className="space-y-4">
                        {items.map((item, index) => (
                            <div key={index} className="flex gap-2 items-end border-b pb-4">
                                <div className="flex-1">
                                    <Label className="text-xs">項目名</Label>
                                    <Input
                                        value={item.item_name}
                                        onChange={(e) => handleItemChange(index, 'item_name', e.target.value)}
                                        placeholder="例: 配管工事一式"
                                        required
                                    />
                                </div>
                                <div className="w-24">
                                    <Label className="text-xs">数量</Label>
                                    <Input
                                        type="number"
                                        value={item.quantity}
                                        onChange={(e) => handleItemChange(index, 'quantity', parseFloat(e.target.value))}
                                        min="0"
                                        step="0.01"
                                        required
                                    />
                                </div>
                                <div className="w-32">
                                    <Label className="text-xs">単価</Label>
                                    <Input
                                        type="number"
                                        value={item.unit_price}
                                        onChange={(e) => handleItemChange(index, 'unit_price', parseInt(e.target.value))}
                                        min="0"
                                        required
                                    />
                                </div>
                                <div className="w-32">
                                    <Label className="text-xs">金額</Label>
                                    <div className="h-10 flex items-center px-3 bg-gray-50 rounded border font-medium">
                                        ¥{item.amount.toLocaleString()}
                                    </div>
                                </div>
                                <Button
                                    type="button"
                                    variant="ghost"
                                    size="icon"
                                    className="text-red-500"
                                    onClick={() => removeItem(index)}
                                    disabled={items.length === 1}
                                >
                                    <Trash2 className="h-4 w-4" />
                                </Button>
                            </div>
                        ))}
                    </div>

                    <div className="mt-6 flex justify-end items-center gap-4">
                        <span className="text-lg font-medium">合計金額:</span>
                        <span className="text-2xl font-bold">¥{calculateTotal().toLocaleString()}</span>
                    </div>
                </div>

                <div className="flex justify-end gap-4">
                    <Button type="button" variant="outline" onClick={() => router.back()}>
                        キャンセル
                    </Button>
                    <Button type="submit" disabled={loading}>
                        {loading ? '保存中...' : '請求書を保存'}
                    </Button>
                </div>
            </form>
        </div>
    );
}

export default function NewInvoicePage() {
    return (
        <Suspense fallback={<div>Loading...</div>}>
            <NewInvoiceForm />
        </Suspense>
    );
}
