import { createClient } from "@/lib/supabase/server";
import { Header } from "@/components/layout/header";
import { Button } from "@/components/ui/button";
import Link from "next/link";
import { Plus } from "lucide-react";
import { MaterialListClient } from "./material-list-client";

export const dynamic = 'force-dynamic';

export default async function MaterialsPage() {
    const supabase = await createClient();
    const { data: models } = await supabase
        .from("product_models")
        .select("*, materials(id, size, unit_price)")
        .order("category", { ascending: true })
        .order("name", { ascending: true });

    return (
        <div className="flex min-h-screen flex-col">
            <Header />
            <main className="flex-1 container py-8">
                <div className="flex items-center justify-between mb-8">
                    <h1 className="text-3xl font-bold tracking-tight">材料マスタ管理</h1>
                    <Link href="/materials/new">
                        <Button>
                            <Plus className="w-4 h-4 mr-2" />
                            新規材料登録
                        </Button>
                    </Link>
                </div>

                <div className="rounded-md">
                    {/* Pass data to Client Component */}
                    {models ? (
                        <MaterialListClient initialModels={models} />
                    ) : (
                        <div>Loading...</div>
                    )}
                </div>
            </main>
        </div>
    );
}
