'use client';

import { useState } from 'react';
import { createClient } from '@/lib/supabase/client';
import { useRouter } from 'next/navigation';
import { Button } from '@/components/ui/button';
import { Header } from '@/components/layout/header';
import { ChevronLeft } from 'lucide-react';
import Link from 'next/link';

export default function NewCustomerPage() {
    const router = useRouter();
    const [loading, setLoading] = useState(false);
    const [error, setError] = useState<string | null>(null);

    const handleSubmit = async (e: React.FormEvent<HTMLFormElement>) => {
        e.preventDefault();
        setLoading(true);
        setError(null);

        const formData = new FormData(e.currentTarget);
        const name = formData.get('name') as string;
        const portalAccessKey = formData.get('portal_access_key') as string;

        if (!name) {
            setError('顧客名は必須です');
            setLoading(false);
            return;
        }

        const supabase = createClient();
        const { error: insertError } = await supabase
            .from('customers')
            .insert({
                name,
                portal_access_key: portalAccessKey || null,
            });

        if (insertError) {
            setError(insertError.message);
            setLoading(false);
        } else {
            router.push('/customers');
            router.refresh();
        }
    };

    return (
        <div className="flex min-h-screen flex-col">
            <Header />
            <main className="flex-1 container py-8">
                <div className="mb-6">
                    <Link
                        href="/customers"
                        className="inline-flex items-center text-sm text-gray-500 hover:text-gray-900 mb-4"
                    >
                        <ChevronLeft className="w-4 h-4 mr-1" />
                        一覧に戻る
                    </Link>
                    <h1 className="text-3xl font-bold tracking-tight">新規顧客登録</h1>
                </div>

                <div className="max-w-2xl border rounded-lg p-8 bg-card text-card-foreground">
                    {error && (
                        <div className="mb-4 p-4 bg-destructive/10 text-destructive rounded-md">
                            {error}
                        </div>
                    )}

                    <form onSubmit={handleSubmit} className="space-y-6">
                        <div className="space-y-2">
                            <label htmlFor="name" className="text-sm font-medium leading-none">
                                顧客名 <span className="text-red-500">*</span>
                            </label>
                            <input
                                id="name"
                                name="name"
                                type="text"
                                placeholder="例: 〇〇市水道局"
                                required
                                className="flex h-10 w-full rounded-md border border-input bg-background px-3 py-2 text-sm ring-offset-background"
                            />
                        </div>

                        <div className="space-y-2">
                            <label htmlFor="portal_access_key" className="text-sm font-medium leading-none">
                                ポータル用アクセスキー (任意)
                            </label>
                            <input
                                id="portal_access_key"
                                name="portal_access_key"
                                type="text"
                                placeholder="例: WATER-001"
                                className="flex h-10 w-full rounded-md border border-input bg-background px-3 py-2 text-sm ring-offset-background"
                            />
                            <p className="text-xs text-muted-foreground">
                                顧客ポータルへのアクセスに使用するIDです。
                            </p>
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
