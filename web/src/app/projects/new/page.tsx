"use client";

import { Button } from "@/components/ui/button";
import { createClient } from "@/lib/supabase/client";
import { useRouter } from "next/navigation";
import { useState } from "react";

export default function NewProjectPage() {
    const router = useRouter();
    const [loading, setLoading] = useState(false);

    async function onSubmit(event: React.FormEvent<HTMLFormElement>) {
        event.preventDefault();
        setLoading(true);

        const formData = new FormData(event.currentTarget);
        const name = formData.get("name") as string;
        const address = formData.get("address") as string;

        const supabase = createClient();
        const { error } = await supabase.from("projects").insert({
            name,
            address,
            status: "estimating", // Default status
        });

        if (error) {
            console.error(error);
            alert("工事の作成に失敗しました");
        } else {
            router.push("/projects");
            router.refresh();
        }
        setLoading(false);
    }

    return (
        <div className="container flex flex-col items-center py-10">
            <div className="w-full max-w-md space-y-6">
                <div className="space-y-2 text-center">
                    <h1 className="text-3xl font-bold">新規工事登録</h1>
                    <p className="text-muted-foreground">
                        新しい工事案件の情報を入力してください。
                    </p>
                </div>
                <form onSubmit={onSubmit} className="space-y-4">
                    <div className="space-y-2">
                        <label htmlFor="name" className="text-sm font-medium leading-none peer-disabled:cursor-not-allowed peer-disabled:opacity-70">
                            工事名
                        </label>
                        <input
                            id="name"
                            name="name"
                            required
                            className="flex h-10 w-full rounded-md border border-input bg-background px-3 py-2 text-sm ring-offset-background file:border-0 file:bg-transparent file:text-sm file:font-medium placeholder:text-muted-foreground focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring focus-visible:ring-offset-2 disabled:cursor-not-allowed disabled:opacity-50"
                            placeholder="例: 〇〇市役所改修工事"
                        />
                    </div>
                    <div className="space-y-2">
                        <label htmlFor="address" className="text-sm font-medium leading-none peer-disabled:cursor-not-allowed peer-disabled:opacity-70">
                            現場住所
                        </label>
                        <input
                            id="address"
                            name="address"
                            className="flex h-10 w-full rounded-md border border-input bg-background px-3 py-2 text-sm ring-offset-background file:border-0 file:bg-transparent file:text-sm file:font-medium placeholder:text-muted-foreground focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring focus-visible:ring-offset-2 disabled:cursor-not-allowed disabled:opacity-50"
                            placeholder="例: 東京都千代田区丸の内1-2-3"
                        />
                    </div>
                    <Button type="submit" className="w-full" disabled={loading}>
                        {loading ? "作成中..." : "工事を作成"}
                    </Button>
                </form>
            </div>
        </div>
    );
}
