import { createClient } from "@/lib/supabase/server";
import { Header } from "@/components/layout/header";
import { ChevronLeft } from "lucide-react";
import Link from "next/link";
import { Button } from "@/components/ui/button";
import { redirect } from "next/navigation";

export default async function EditCustomerPage({
    params,
}: {
    params: Promise<{ id: string }>;
}) {
    const supabase = await createClient();
    const { id: customerId } = await params;

    // Fetch customer
    const { data: customer } = await supabase
        .from("customers")
        .select("*")
        .eq("id", customerId)
        .single();

    if (!customer) {
        return <div>Customer not found</div>;
    }

    async function updateCustomer(formData: FormData) {
        "use server";
        const name = formData.get("name") as string;
        const portalAccessKey = formData.get("portal_access_key") as string;

        const supabase = await createClient();
        await supabase
            .from("customers")
            .update({
                name,
                portal_access_key: portalAccessKey || null,
            })
            .eq("id", customerId);

        redirect("/customers");
    }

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
                    <h1 className="text-3xl font-bold tracking-tight">顧客編集</h1>
                </div>

                <div className="max-w-2xl border rounded-lg p-8 bg-card text-card-foreground">
                    <form action={updateCustomer} className="space-y-6">
                        <div className="space-y-2">
                            <label htmlFor="name" className="text-sm font-medium leading-none">
                                顧客名 <span className="text-red-500">*</span>
                            </label>
                            <input
                                id="name"
                                name="name"
                                type="text"
                                defaultValue={customer.name}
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
                                defaultValue={customer.portal_access_key || ""}
                                placeholder="例: WATER-001"
                                className="flex h-10 w-full rounded-md border border-input bg-background px-3 py-2 text-sm ring-offset-background"
                            />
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
