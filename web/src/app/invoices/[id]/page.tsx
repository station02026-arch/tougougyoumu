'use client';

import { useEffect, useState } from 'react';
import { useRouter, useParams } from 'next/navigation';
import { createClient } from '@/lib/supabase/client';
import { Button } from '@/components/ui/button';
import { ArrowLeft, Printer, CheckCircle, Send } from 'lucide-react';
import Link from 'next/link';

type InvoiceDetail = {
    id: number;
    total_amount: number;
    status: string;
    issue_date: string;
    projects: {
        name: string;
        address: string | null;
        customers: {
            name: string;
            address: string | null;
        } | null;
    } | null;
};

type InvoiceItem = {
    id: number;
    item_name: string;
    quantity: number;
    unit_price: number;
    amount: number;
};

export default function InvoiceDetailPage() {
    const router = useRouter();
    const params = useParams();
    const id = params.id as string;

    const [invoice, setInvoice] = useState<InvoiceDetail | null>(null);
    const [items, setItems] = useState<InvoiceItem[]>([]);
    const [loading, setLoading] = useState(true);
    const [errorMessage, setErrorMessage] = useState<string | null>(null);
    const supabase = createClient();

    useEffect(() => {
        if (id) {
            fetchInvoiceDetails();
        }
    }, [id]);

    const fetchInvoiceDetails = async () => {
        try {
            // Fetch Invoice
            const { data: invoiceData, error: invoiceError } = await supabase
                .from('invoices')
                .select(`
          *,
          projects (
            name,
            address,
            customers (
              name,
              address
            )
          )
        `)
                .eq('id', id)
                .single();

            if (invoiceError) throw invoiceError;
            setInvoice(invoiceData as any);

            // Fetch Items
            const { data: itemsData, error: itemsError } = await supabase
                .from('invoice_items')
                .select('*')
                .eq('invoice_id', id);

            if (itemsError) throw itemsError;
            setItems(itemsData || []);

        } catch (error: any) {
            console.error('Error fetching invoice:', error);
            setErrorMessage(error.message || 'エラーが発生しました');
        } finally {
            setLoading(false);
        }
    };

    const updateStatus = async (newStatus: string) => {
        if (!confirm('ステータスを更新しますか？')) return;

        try {
            const { error } = await supabase
                .from('invoices')
                .update({ status: newStatus })
                .eq('id', id);

            if (error) throw error;
            fetchInvoiceDetails(); // Refresh
        } catch (error) {
            console.error('Error updating status:', error);
            alert('更新に失敗しました');
        }
    };

    if (loading) return <div className="p-8">読み込み中...</div>;
    if (errorMessage) return <div className="p-8 text-red-500">エラー: {errorMessage}</div>;
    if (!invoice) return <div className="p-8">請求書が見つかりません (ID: {id})</div>;

    return (
        <div className="container mx-auto py-8 max-w-4xl">
            <div className="flex justify-between items-center mb-6 print:hidden">
                <Link href="/invoices">
                    <Button variant="ghost">
                        <ArrowLeft className="mr-2 h-4 w-4" />
                        一覧に戻る
                    </Button>
                </Link>
                <div className="space-x-2">
                    {invoice.status === 'draft' && (
                        <Button onClick={() => updateStatus('issued')} className="bg-blue-600 hover:bg-blue-700">
                            <Send className="mr-2 h-4 w-4" />
                            発行する
                        </Button>
                    )}
                    {invoice.status === 'issued' && (
                        <Button onClick={() => updateStatus('paid')} className="bg-green-600 hover:bg-green-700">
                            <CheckCircle className="mr-2 h-4 w-4" />
                            入金済にする
                        </Button>
                    )}
                    <Button variant="outline" onClick={() => window.print()}>
                        <Printer className="mr-2 h-4 w-4" />
                        印刷
                    </Button>
                </div>
            </div>

            <div className="bg-white shadow-lg rounded-lg p-8 print:shadow-none">
                {/* Header */}
                <div className="flex justify-between items-start border-b pb-8 mb-8">
                    <div>
                        <h1 className="text-3xl font-bold text-gray-800">請求書</h1>
                        <p className="text-gray-500 mt-2">No. {invoice.id}</p>
                        <p className="text-gray-500">発行日: {invoice.issue_date}</p>
                    </div>
                    <div className="text-right">
                        <div className="text-xl font-bold mb-2">請求書発行元</div>
                        <p>株式会社 〇〇建設</p>
                        <p>〒000-0000 東京都新宿区...</p>
                    </div>
                </div>

                {/* Customer Info */}
                <div className="mb-8">
                    <h2 className="text-lg font-semibold border-b w-fit border-black px-2 mb-2">
                        {invoice.projects?.customers?.name || '得意先名なし'} 御中
                    </h2>
                    <p className="text-sm text-gray-600">
                        案件名: {invoice.projects?.name}
                    </p>
                    <p className="text-sm text-gray-600">
                        場所: {invoice.projects?.address || '-'}
                    </p>
                </div>

                {/* Total Amount */}
                <div className="bg-gray-50 p-4 rounded text-center mb-8">
                    <p className="text-sm text-gray-500 mb-1">ご請求金額</p>
                    <p className="text-3xl font-bold">¥{invoice.total_amount.toLocaleString()}</p>
                </div>

                {/* Items Table */}
                <table className="w-full mb-8">
                    <thead>
                        <tr className="border-b-2 border-gray-800">
                            <th className="text-left py-2 font-semibold">品目</th>
                            <th className="text-right py-2 font-semibold">数量</th>
                            <th className="text-right py-2 font-semibold">単価</th>
                            <th className="text-right py-2 font-semibold">金額</th>
                        </tr>
                    </thead>
                    <tbody>
                        {items.map((item) => (
                            <tr key={item.id} className="border-b border-gray-200">
                                <td className="py-3">{item.item_name}</td>
                                <td className="py-3 text-right">{item.quantity}</td>
                                <td className="py-3 text-right">¥{item.unit_price.toLocaleString()}</td>
                                <td className="py-3 text-right font-medium">¥{item.amount.toLocaleString()}</td>
                            </tr>
                        ))}
                    </tbody>
                    <tfoot>
                        <tr>
                            <td colSpan={3} className="pt-4 text-right font-bold">小計</td>
                            <td className="pt-4 text-right font-bold">¥{invoice.total_amount.toLocaleString()}</td>
                        </tr>
                        <tr>
                            <td colSpan={3} className="text-right text-sm text-gray-500">(消費税 10%)</td>
                            <td className="text-right text-sm text-gray-500">¥{Math.floor(invoice.total_amount * 0.1).toLocaleString()}</td>
                        </tr>
                        <tr className="text-lg">
                            <td colSpan={3} className="pt-2 text-right font-bold">合計</td>
                            <td className="pt-2 text-right font-bold">¥{Math.floor(invoice.total_amount * 1.1).toLocaleString()}</td>
                        </tr>
                    </tfoot>
                </table>

                {/* Notes */}
                <div className="border-t pt-8 mt-8 text-sm text-gray-500">
                    <p>お振込期限: 発行日から30日以内にお願いいたします。</p>
                    <p>お振込先: 〇〇銀行 〇〇支店 普通 1234567 カ）〇〇ケンセツ</p>
                </div>
            </div>
        </div>
    );
}
