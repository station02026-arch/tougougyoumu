import { Button } from "@/components/ui/button";
import { Header } from "@/components/layout/header";
import Link from "next/link";

export default function Home() {
  return (
    <div className="flex min-h-screen flex-col">
      <Header />
      <main className="flex-1">
        <section className="space-y-6 pb-8 pt-6 md:pb-12 md:pt-10 lg:py-32">
          <div className="container flex max-w-[64rem] flex-col items-center gap-4 text-center">
            <h1 className="font-heading text-3xl sm:text-5xl md:text-6xl lg:text-7xl">
              建設業統合管理システム
            </h1>
            <p className="max-w-[42rem] leading-normal text-muted-foreground sm:text-xl sm:leading-8">
              事務と現場をシームレスに連携。
              工事管理、図面作成、写真管理、請求業務を一元化します。
            </p>
            <div className="space-x-4">
              <Link href="/projects">
                <Button size="lg">工事一覧を見る</Button>
              </Link>
              <Link href="/materials">
                <Button variant="outline" size="lg">マスタ管理</Button>
              </Link>
            </div>
          </div>
        </section>
      </main>
    </div>
  );
}
