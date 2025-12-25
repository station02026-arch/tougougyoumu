import { createClient } from "@/lib/supabase/server";
import { DrawingEditor } from "@/components/drawing/drawing-editor";
import Link from 'next/link';
import { ArrowLeft } from 'lucide-react';

export const dynamic = 'force-dynamic';

export default async function ProjectPage({
    params,
}: {
    params: Promise<{ id: string }>;
}) {
    const { id: projectId } = await params;
    const supabase = await createClient();

    // Fetch project details
    const { data: project } = await supabase
        .from("projects")
        .select("*")
        .eq("id", projectId)
        .single();

    // Fetch drawing
    const { data: drawing } = await supabase
        .from("drawings")
        .select("*")
        .eq("project_id", projectId)
        .order("created_at", { ascending: false })
        .limit(1)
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

    // 1. Fetch Materials (Integer IDs used in Drawing Data refer to THIS table)
    const { data: materials } = await supabase
        .from("materials")
        .select("id, name, size, drawing_master_id, product_models(name)");

    // 2. Fetch Drawing Masters (For DisplayName override)
    const { data: drawingMasters } = await supabase
        .from("drawing_masters")
        .select("id, name, display_name");

    // Helper Map: MasterID -> MasterData
    const masterLookup = (drawingMasters || []).reduce((acc, curr) => {
        acc[curr.id] = {
            name: curr.name,
            display_name: curr.display_name
        };
        return acc;
    }, {} as Record<number, { name: string; display_name?: string }>);

    // 3. Construct MaterialMap: MaterialID (Int) -> Resolved Data
    // DrawingElement.properties['material_id'] matches materials.id
    const materialMap = (materials || []).reduce((acc, curr: any) => {
        const master = curr.drawing_master_id ? masterLookup[curr.drawing_master_id] : null;
        const modelName = curr.product_models && !Array.isArray(curr.product_models) ? curr.product_models.name : (Array.isArray(curr.product_models) && curr.product_models[0] ? curr.product_models[0].name : null);

        acc[String(curr.id)] = {
            name: modelName || curr.name,
            size: curr.size, // "Φ13" comes from here!
            display_name: master?.display_name
        };
        return acc;
    }, {} as Record<string, { name: string; size: string | null; display_name?: string }>);

    const drawingElements = (drawing?.drawing_data || []).map((el: any) => {
        // Data Normalization for Cross-Platform Compatibility
        // Mobile expects materialMasterId at top level, but legacy data stash it in properties['material_id']
        // We promote it here so it gets saved correctly, and so DrawingCanvas uses it consistently.
        if (!el.materialMasterId && el.properties && el.properties['material_id']) {
            return {
                ...el,
                materialMasterId: el.properties['material_id']
            };
        }
        return el;
    });

    return (
        <div className="p-8 max-w-6xl mx-auto space-y-8">
            <div className="flex items-center gap-4">
                <Link
                    href="/dashboard"
                    className="p-2 hover:bg-gray-100 rounded-full transition-colors"
                >
                    <ArrowLeft className="w-6 h-6" />
                </Link>
                <div>
                    <h1 className="text-2xl font-bold">{project.name}</h1>
                    <p className="text-gray-500">{project.address || "住所未登録"}</p>
                </div>
            </div>

            <div className="grid grid-cols-1 lg:grid-cols-3 gap-8">
                {/* Main Content (Drawing Editor) */}
                <div className="lg:col-span-2 space-y-6">
                    <div className="bg-white rounded-xl shadow-sm border p-6">
                        <DrawingEditor
                            initialElements={drawingElements}
                            projectId={projectId}
                            materialMap={materialMap}
                        />
                    </div>
                </div>

                {/* Sidebar (Invoices, etc.) */}
                <div className="space-y-6">
                    <div className="bg-white rounded-xl shadow-sm border p-6">
                        <h2 className="font-semibold mb-4">請求書</h2>
                        <div className="space-y-3">
                            {/* ... existing invoice list ... */}
                            <p className="text-sm text-gray-500">機能実装中...</p>
                        </div>
                    </div>
                </div>
            </div>
        </div>
    );
}
