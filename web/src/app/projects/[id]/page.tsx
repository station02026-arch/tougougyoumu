import { createClient } from "@/lib/supabase/server";
import { Header } from "@/components/layout/header";
import { DrawingCanvas } from "@/components/drawing/drawing-canvas";
import Link from "next/link";
import { Button } from "@/components/ui/button";
import { ChevronLeft, Plus } from "lucide-react";

export default async function ProjectDetailPage({
    params,
}: {
    params: Promise<{ id: string }>;
}) {
    const supabase = await createClient();
    const { id: projectId } = await params;

    // Fetch project details
    const { data: project } = await supabase
        .from("projects")
        .select("*")
        .eq("id", projectId)
        .single();

    // Fetch drawing data
    const { data: drawing } = await supabase
        .from("drawings")
        .select("*")
        .eq("project_id", projectId)
        .maybeSingle();

    // Fetch invoices
    const { data: invoices } = await supabase
        .from("invoices")
        .select("*")
        .eq("project_id", projectId)
        .order("created_at", { ascending: false });

    if (!project) {
        return <div>Project not found</div>;
    }

    const drawingElements = drawing?.drawing_data || [];

    return (
        <div className="flex min-h-screen flex-col">
            <Header />
            <main className="flex-1 container py-8">
                <div className="mb-6">
                    <Link
                        href="/projects"
                        className="inline-flex items-center text-sm text-gray-500 hover:text-gray-900 mb-4"
                    >
                        <ChevronLeft className="w-4 h-4 mr-1" />
                        工事一覧に戻る
                    </Link>
                    <h1 className="text-3xl font-bold tracking-tight">{project.name}</h1>
                    <p className="text-muted-foreground mt-2">
                        {project.address || "住所未登録"}
                    </p>
                </div>

                <div className="grid grid-cols-1 lg:grid-cols-3 gap-8">
                    <div className="lg:col-span-2 space-y-8">
                        {/* Drawing Section */}
                        <div>
                            <h2 className="text-xl font-semibold mb-4">配管図面</h2>
                            {drawingElements.length > 0 ? (
                                <DrawingCanvas elements={drawingElements} />
                            ) : (
                                <div className="border rounded-lg h-[400px] flex items-center justify-center bg-gray-50 text-gray-500">
                                    図面データがありません
                                </div>
                            )}
                        </div>
                    </div>

                    <div className="space-y-6">
                        {/* Project Info Card */}
                        <div className="border rounded-lg p-6 bg-card">
                            <h2 className="text-xl font-semibold mb-4">工事情報</h2>
                            <div className="space-y-4">
                                <div>
                                    <label className="text-sm font-medium text-gray-500">
                                        ステータス
                                    </label>
                                    <div className="mt-1">
                                        <span className="inline-flex items-center rounded-full border px-2.5 py-0.5 text-xs font-semibold border-transparent bg-secondary text-secondary-foreground">
                                            {project.status}
                                        </span>
                                    </div>
                                </div>
                                <div>
                                    <label className="text-sm font-medium text-gray-500">
                                        作成日
                                    </label>
                                    <p className="mt-1 text-sm">
                                        {new Date(project.created_at).toLocaleDateString("ja-JP")}
                                    </p>
                                </div>
                            </div>
                        </div>

                        {/* Invoices Card */}
                        <div className="border rounded-lg p-6 bg-card">
                            <div className="flex justify-between items-center mb-4">
                                <h2 className="text-xl font-semibold">請求書</h2>
                                <Link href={`/invoices/new?projectId=${projectId}`}>
                                    <Button size="sm" variant="outline">
                                        < Plus className="w-4 h-4" />
                                    </Button>
                                </Link>
                            </div>

                            {invoices && invoices.length > 0 ? (
                                <div className="space-y-3">
                                    {invoices.map((invoice) => (
                                        <Link
                                            key={invoice.id}
                                            href={`/invoices/${invoice.id}`}
                                            className="block p-3 border rounded hover:bg-gray-50 transition-colors"
                                        >
                                            <div className="flex justify-between items-center">
                                                <span className="font-medium text-sm">#{invoice.id}</span>
                                                <span className={`text-xs px-2 py-0.5 rounded ${invoice.status === 'paid' ? 'bg-green-100 text-green-800' :
                                                    invoice.status === 'issued' ? 'bg-blue-100 text-blue-800' :
                                                        'bg-gray-100 text-gray-800'
                                                    }`}>
                                                    {invoice.status === 'draft' ? '下書き' :
                                                        invoice.status === 'issued' ? '発行済' : '入金済'}
                                                </span>
                                            </div>
                                            <div className="mt-2 text-right font-bold">
                                                ¥{invoice.total_amount.toLocaleString()}
                                            </div>
                                        </Link>
                                    ))}
                                </div>
                            ) : (
                                <p className="text-sm text-gray-500">請求書はまだありません</p>
                            )}

                            {/* Auto Generate Button */}
                            <div className="mt-4 pt-4 border-t">
                                <form action="/api/invoices/generate" method="POST">
                                    {/* Note: In a real app we'd use a Client Component for this interaction */}
                                    <Link href="/invoices">
                                        <Button className="w-full" variant="secondary">
                                            請求管理へ移動
                                        </Button>
                                    </Link>
                                </form>
                            </div>
                        </div>
                    </div>
                </div>
            </main>
        </div>
    );
}
