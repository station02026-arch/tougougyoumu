import { createClient } from "@/lib/supabase/server";
import { Header } from "@/components/layout/header";
import { Button } from "@/components/ui/button";
import Link from "next/link";
import { Plus, Trash2, Edit } from "lucide-react";
import { revalidatePath } from "next/cache";

export default async function DrawingMastersPage() {
    const supabase = await createClient();

    // Fetch Families with a count of their variants (masters)
    // Note: Supabase's count handling in join might be tricky for simple select.
    // Let's simple fetch families.
    const { data: families } = await supabase
        .from("drawing_families")
        .select("*, drawing_masters(count)")
        .order("name", { ascending: true });

    return (
        <div className="flex min-h-screen flex-col">
            <Header />
            <main className="flex-1 container py-8">
                <div className="flex items-center justify-between mb-8">
                    <h1 className="text-3xl font-bold tracking-tight">作図マスタ管理 (Family)</h1>
                    <div className="flex gap-2">
                        <Link href="/drawing-menu-groups">
                            <Button variant="outline">
                                メニューグループ管理
                            </Button>
                        </Link>
                        <Link href="/drawing-masters/new">
                            <Button>
                                <Plus className="w-4 h-4 mr-2" />
                                新規作図マスタ
                            </Button>
                        </Link>
                    </div>
                </div>

                <div className="rounded-md border">
                    <div className="relative w-full overflow-auto">
                        <table className="w-full caption-bottom text-sm">
                            <thead className="[&_tr]:border-b">
                                <tr className="border-b transition-colors hover:bg-muted/50 data-[state=selected]:bg-muted">
                                    <th className="h-12 px-4 text-left align-middle font-medium text-gray-500">
                                        名称
                                    </th>
                                    <th className="h-12 px-4 text-left align-middle font-medium text-gray-500">
                                        形状タイプ
                                    </th>
                                    <th className="h-12 px-4 text-left align-middle font-medium text-gray-500">
                                        バリエーション数
                                    </th>
                                    <th className="h-12 px-4 text-right align-middle font-medium text-gray-500">
                                        操作
                                    </th>
                                </tr>
                            </thead>
                            <tbody className="[&_tr:last-child]:border-0">
                                {families && families.length > 0 ? (
                                    families.map((family) => (
                                        <tr
                                            key={family.id}
                                            className="border-b transition-colors hover:bg-gray-50"
                                        >
                                            <td className="p-4 align-middle font-medium">
                                                {family.name}
                                            </td>
                                            <td className="p-4 align-middle">{family.shape_type}</td>
                                            <td className="p-4 align-middle font-mono text-gray-500">
                                                {family.drawing_masters?.[0]?.count || 0} variants
                                            </td>
                                            <td className="p-4 align-middle text-right">
                                                <div className="flex justify-end gap-2">
                                                    <Link href={`/drawing-masters/${family.id}/edit`} className="inline-flex items-center justify-center rounded-md text-sm font-medium transition-colors focus-visible:outline-none focus-visible:ring-1 focus-visible:ring-ring disabled:pointer-events-none disabled:opacity-50 hover:bg-accent hover:text-accent-foreground h-8 rounded-md px-3 text-xs border border-transparent">
                                                        <Edit className="w-4 h-4 mr-1" />
                                                        編集
                                                    </Link>
                                                    <form action={async () => {
                                                        'use server';
                                                        // Import the action dynamically or define here (but action needs to be imported)
                                                        // We will use the action we defined in actions.ts
                                                        // Importing actions in server component is fine.
                                                        const { deleteDrawingFamily } = await import('./actions');
                                                        await deleteDrawingFamily(family.id);
                                                    }}>
                                                        <Button variant="ghost" size="icon" className="text-destructive">
                                                            <Trash2 className="w-4 h-4" />
                                                        </Button>
                                                    </form>
                                                </div>
                                            </td>
                                        </tr>
                                    ))
                                ) : (
                                    <tr>
                                        <td
                                            colSpan={4}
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
