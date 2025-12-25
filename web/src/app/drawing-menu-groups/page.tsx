import { Header } from "@/components/layout/header";
import { Button } from "@/components/ui/button";
import Link from "next/link";
import { Plus, Trash2, Edit } from "lucide-react";
import { getMenuGroups, deleteMenuGroup } from "./actions";
import { DeleteMenuGroupButton } from "./delete-button"; // Import Actions

export default async function DrawingMenuGroupsPage() {
    const groups = await getMenuGroups();

    return (
        <div className="flex min-h-screen flex-col">
            <Header />
            <main className="flex-1 container py-8">
                <div className="flex items-center justify-between mb-8">
                    <h1 className="text-3xl font-bold tracking-tight">作図メニューグループ管理 (Menu Groups)</h1>
                    <Link href="/drawing-menu-groups/new">
                        <Button>
                            <Plus className="w-4 h-4 mr-2" />
                            新規グループ
                        </Button>
                    </Link>
                </div>

                <div className="rounded-md border">
                    <div className="relative w-full overflow-auto">
                        <table className="w-full caption-bottom text-sm">
                            <thead className="[&_tr]:border-b">
                                <tr className="border-b transition-colors hover:bg-muted/50 data-[state=selected]:bg-muted">
                                    <th className="h-12 px-4 text-left align-middle font-medium text-gray-500">順序</th>
                                    <th className="h-12 px-4 text-left align-middle font-medium text-gray-500">名称</th>
                                    <th className="h-12 px-4 text-left align-middle font-medium text-gray-500">カテゴリ</th>
                                    <th className="h-12 px-4 text-left align-middle font-medium text-gray-500">Icon Key</th>
                                    <th className="h-12 px-4 text-right align-middle font-medium text-gray-500">操作</th>
                                </tr>
                            </thead>
                            <tbody className="[&_tr:last-child]:border-0">
                                {groups && groups.length > 0 ? (
                                    groups.map((group) => (
                                        <tr
                                            key={group.id}
                                            className="border-b transition-colors hover:bg-gray-50"
                                        >
                                            <td className="p-4 align-middle">{group.sort_order}</td>
                                            <td className="p-4 align-middle font-medium">{group.name}</td>
                                            <td className="p-4 align-middle">{group.category}</td>
                                            <td className="p-4 align-middle font-mono text-xs">{group.icon_key || '-'}</td>
                                            <td className="p-4 align-middle text-right">
                                                <div className="flex justify-end gap-2">
                                                    <Link href={`/drawing-menu-groups/${group.id}/edit`}>
                                                        <Button variant="ghost" size="sm">
                                                            <Edit className="w-4 h-4 mr-1" />
                                                            編集
                                                        </Button>
                                                    </Link>
                                                    <DeleteMenuGroupButton id={group.id} />
                                                </div>
                                            </td>
                                        </tr>
                                    ))
                                ) : (
                                    <tr>
                                        <td
                                            colSpan={5}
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
