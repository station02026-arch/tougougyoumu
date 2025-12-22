import { createClient } from "@/lib/supabase/server";
import { Header } from "@/components/layout/header";
import { Button } from "@/components/ui/button";
import Link from "next/link";
import { Plus, Trash2 } from "lucide-react";
import { revalidatePath } from "next/cache";

export default async function DrawingMastersPage() {
    const supabase = await createClient();
    const { data: masters } = await supabase
        .from("drawing_masters")
        .select("*")
        .order("name", { ascending: true });

    return (
        <div className="flex min-h-screen flex-col">
            <Header />
            <main className="flex-1 container py-8">
                <div className="flex items-center justify-between mb-8">
                    <h1 className="text-3xl font-bold tracking-tight">作図マスタ管理</h1>
                    <Link href="/drawing-masters/new">
                        <Button>
                            <Plus className="w-4 h-4 mr-2" />
                            新規作図マスタ
                        </Button>
                    </Link>
                </div>

                <div className="rounded-md border">
                    <div className="relative w-full overflow-auto">
                        <table className="w-full caption-bottom text-sm">
                            <thead className="[&_tr]:border-b">
                                <tr className="border-b transition-colors hover:bg-muted/50 data-[state=selected]:bg-muted">
                                    <th className="h-12 px-4 text-left align-middle font-medium text-muted-foreground">
                                        名称
                                    </th>
                                    <th className="h-12 px-4 text-left align-middle font-medium text-muted-foreground">
                                        形状タイプ
                                    </th>
                                    <th className="h-12 px-4 text-right align-middle font-medium text-muted-foreground">
                                        操作
                                    </th>
                                </tr>
                            </thead>
                            <tbody className="[&_tr:last-child]:border-0">
                                {masters && masters.length > 0 ? (
                                    masters.map((master) => (
                                        <tr
                                            key={master.id}
                                            className="border-b transition-colors hover:bg-muted/50 data-[state=selected]:bg-muted"
                                        >
                                            <td className="p-4 align-middle font-medium">
                                                {master.name}
                                            </td>
                                            <td className="p-4 align-middle">{master.shape_type}</td>
                                            <td className="p-4 align-middle text-right">
                                                <Link href={`/drawing-masters/${master.id}/edit`}>
                                                    <Button variant="ghost" size="sm">
                                                        編集
                                                    </Button>
                                                </Link>
                                                <form action={async () => {
                                                    'use server';
                                                    const supabase = await createClient();
                                                    await supabase.from('drawing_masters').delete().eq('id', master.id);
                                                    revalidatePath('/drawing-masters');
                                                }}>
                                                    <Button variant="ghost" size="icon" className="text-destructive">
                                                        <Trash2 className="w-4 h-4" />
                                                    </Button>
                                                </form>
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
                </div>
            </main>
        </div>
    );
}
