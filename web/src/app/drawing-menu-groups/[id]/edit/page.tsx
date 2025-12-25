import { Header } from "@/components/layout/header";
import { Button } from "@/components/ui/button";
import Link from "next/link";
import { ChevronLeft } from "lucide-react";
import { getMenuGroup, updateMenuGroup } from "../../actions";
import { notFound } from "next/navigation";

export default async function EditMenuGroupPage({ params }: { params: Promise<{ id: string }> }) {
    const { id: idStr } = await params;
    const id = parseInt(idStr);
    const group = await getMenuGroup(id);

    if (!group) {
        notFound();
    }

    const updateAction = updateMenuGroup.bind(null, id);

    return (
        <div className="flex min-h-screen flex-col">
            <Header />
            <main className="flex-1 container py-8">
                <div className="mb-6">
                    <Link
                        href="/drawing-menu-groups"
                        className="inline-flex items-center text-sm text-gray-500 hover:text-gray-900 mb-4"
                    >
                        <ChevronLeft className="w-4 h-4 mr-1" />
                        一覧に戻る
                    </Link>
                    <h1 className="text-3xl font-bold tracking-tight">メニューグループ編集</h1>
                </div>

                <div className="max-w-xl border rounded-lg p-8 bg-white shadow-sm">
                    <form action={updateAction} className="space-y-6">
                        <div className="space-y-2">
                            <label className="text-sm font-medium">名称 (Name)</label>
                            <input
                                name="name"
                                defaultValue={group.name}
                                required
                                className="flex h-10 w-full rounded-md border border-gray-200 px-3 py-2 text-sm"
                            />
                        </div>

                        <div className="space-y-2">
                            <label className="text-sm font-medium">カテゴリ (Category)</label>
                            <select
                                name="category"
                                defaultValue={group.category}
                                required
                                className="flex h-10 w-full rounded-md border border-gray-200 px-3 py-2 text-sm"
                            >
                                <option value="">選択してください</option>
                                <option value="継手">継手</option>
                                <option value="バルブ">バルブ</option>
                                <option value="量水器">量水器</option>
                                <option value="その他">その他</option>
                                <option value="Eras">Eras (エラス)</option>
                            </select>
                        </div>

                        <div className="space-y-2">
                            <label className="text-sm font-medium">Icon Key (Optional)</label>
                            <input
                                name="icon_key"
                                defaultValue={group.icon_key || ''}
                                placeholder="例: eras_main"
                                className="flex h-10 w-full rounded-md border border-gray-200 px-3 py-2 text-sm"
                            />
                        </div>

                        <div className="grid grid-cols-2 gap-4">
                            <div className="space-y-2">
                                <label className="text-sm font-medium">表示順 (Sort Order)</label>
                                <input
                                    name="sort_order"
                                    type="number"
                                    defaultValue={group.sort_order}
                                    className="flex h-10 w-full rounded-md border border-gray-200 px-3 py-2 text-sm"
                                />
                            </div>
                            <div className="space-y-2">
                                <label className="text-sm font-medium">表示行 (Display Row)</label>
                                <select
                                    name="row_index"
                                    defaultValue={group.row_index || 1}
                                    className="flex h-10 w-full rounded-md border border-gray-200 px-3 py-2 text-sm"
                                >
                                    <option value="1">1行目 (上段)</option>
                                    <option value="2">2行目 (下段)</option>
                                </select>
                            </div>
                        </div>

                        <div className="pt-4">
                            <Button type="submit" className="w-full">
                                更新する
                            </Button>
                        </div>
                    </form>
                </div>
            </main>
        </div>
    );
}
