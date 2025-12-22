import { createClient } from "@/lib/supabase/server";
import { Header } from "@/components/layout/header";
import { Button } from "@/components/ui/button";
import Link from "next/link";
import { Plus } from "lucide-react";

export default async function CustomersPage() {
    const supabase = await createClient();
    const { data: customers } = await supabase
        .from("customers")
        .select("*")
        .order("created_at", { ascending: false });

    return (
        <div className="flex min-h-screen flex-col">
            <Header />
            <main className="flex-1 container py-8">
                <div className="flex items-center justify-between mb-8">
                    <h1 className="text-3xl font-bold tracking-tight">顧客管理</h1>
                    <Link href="/customers/new">
                        <Button>
                            <Plus className="w-4 h-4 mr-2" />
                            新規顧客登録
                        </Button>
                    </Link>
                </div>

                <div className="rounded-md border">
                    <table className="w-full caption-bottom text-sm">
                        <thead className="[&_tr]:border-b">
                            <tr className="border-b transition-colors hover:bg-muted/50 data-[state=selected]:bg-muted">
                                <th className="h-12 px-4 text-left align-middle font-medium text-muted-foreground">
                                    顧客名
                                </th>
                                <th className="h-12 px-4 text-left align-middle font-medium text-muted-foreground pl-0">
                                    ポータルキー
                                </th>
                                <th className="h-12 px-4 text-left align-middle font-medium text-muted-foreground w-[100px]">
                                    操作
                                </th>
                            </tr>
                        </thead>
                        <tbody className="[&_tr:last-child]:border-0">
                            {customers && customers.length > 0 ? (
                                customers.map((customer) => (
                                    <tr
                                        key={customer.id}
                                        className="border-b transition-colors hover:bg-muted/50 data-[state=selected]:bg-muted"
                                    >
                                        <td className="p-4 align-middle font-medium">
                                            {customer.name}
                                        </td>
                                        <td className="p-4 align-middle pl-0">
                                            {customer.portal_access_key ? (
                                                <code className="relative rounded bg-muted px-[0.3rem] py-[0.2rem] font-mono text-sm font-semibold">
                                                    {customer.portal_access_key}
                                                </code>
                                            ) : (
                                                <span className="text-muted-foreground text-xs">-</span>
                                            )}
                                        </td>
                                        <td className="p-4 align-middle text-right">
                                            <Link href={`/customers/${customer.id}/edit`}>
                                                <Button variant="ghost" size="sm">
                                                    編集
                                                </Button>
                                            </Link>
                                        </td>
                                    </tr>
                                ))
                            ) : (
                                <tr>
                                    <td
                                        colSpan={3}
                                        className="p-4 align-middle text-center text-muted-foreground"
                                    >
                                        データがありません
                                    </td>
                                </tr>
                            )}
                        </tbody>
                    </table>
                </div>
            </main>
        </div>
    );
}
