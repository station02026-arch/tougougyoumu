import { createClient } from "@/lib/supabase/server";
import { Button } from "@/components/ui/button";
import Link from "next/link";
import { Header } from "@/components/layout/header";

export default async function ProjectsPage() {
    const supabase = await createClient();
    const { data: projects } = await supabase.from("projects").select("*");

    return (
        <div className="flex min-h-screen flex-col">
            <Header />
            <main className="flex-1 container py-8">
                <div className="flex items-center justify-between mb-8">
                    <h1 className="text-3xl font-bold tracking-tight">工事案件一覧</h1>
                    <Link href="/projects/new">
                        <Button>新規工事登録</Button>
                    </Link>
                </div>

                {projects && projects.length > 0 ? (
                    <div className="grid gap-4 md:grid-cols-2 lg:grid-cols-3">
                        {projects.map((project) => (
                            <Link href={`/projects/${project.id}`} key={project.id}>
                                <div
                                    className="rounded-lg border bg-card text-card-foreground shadow-sm p-6 hover:shadow-md transition-shadow cursor-pointer"
                                >
                                    <div className="flex flex-col space-y-1.5">
                                        <h3 className="font-semibold leading-none tracking-tight">
                                            {project.name}
                                        </h3>
                                        <p className="text-sm text-muted-foreground">
                                            {project.address || "住所未登録"}
                                        </p>
                                    </div>
                                    <div className="mt-4">
                                        <span className="inline-flex items-center rounded-full border px-2.5 py-0.5 text-xs font-semibold transition-colors focus:outline-none focus:ring-2 focus:ring-ring focus:ring-offset-2 border-transparent bg-secondary text-secondary-foreground hover:bg-secondary/80">
                                            {project.status}
                                        </span>
                                    </div>
                                </div>
                            </Link>
                        ))}
                    </div>
                ) : (
                    <div className="flex min-h-[400px] flex-col items-center justify-center rounded-md border border-dashed p-8 text-center animate-in fade-in-50">
                        <div className="mx-auto flex max-w-[420px] flex-col items-center justify-center text-center">
                            <h3 className="mt-4 text-lg font-semibold">工事案件がありません</h3>
                            <p className="mb-4 mt-2 text-sm text-muted-foreground">
                                まだ工事が登録されていません。新規工事登録から作成してください。
                            </p>
                            <Link href="/projects/new">
                                <Button>新規工事登録</Button>
                            </Link>
                        </div>
                    </div>
                )}
            </main>
        </div>
    );
}
