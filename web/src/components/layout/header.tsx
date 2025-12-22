import Link from "next/link"

export function Header() {
    return (
        <header className="sticky top-0 z-50 w-full border-b bg-background/95 backdrop-blur supports-[backdrop-filter]:bg-background/60">
            <div className="container flex h-14 items-center">
                <div className="mr-4 hidden md:flex">
                    <Link href="/" className="mr-6 flex items-center space-x-2">
                        <span className="hidden font-bold sm:inline-block">
                            建設管理システム
                        </span>
                    </Link>
                    <nav className="flex items-center space-x-6 text-sm font-medium">
                        <Link href="/projects" className="text-sm font-medium hover:text-primary">
                            案件一覧
                        </Link>
                        <Link href="/customers" className="text-sm font-medium hover:text-primary">
                            得意先管理
                        </Link>
                        <Link href="/materials" className="text-sm font-medium hover:text-primary">
                            材料マスタ
                        </Link>
                        <Link href="/invoices" className="text-sm font-medium hover:text-primary">
                            請求書作成
                        </Link>
                        <Link href="/drawing-masters" className="text-sm font-medium hover:text-primary">
                            作図マスタ
                        </Link>
                    </nav>
                </div>
            </div>
        </header>
    )
}

