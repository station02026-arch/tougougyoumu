'use client';

import { useState, useMemo, useEffect } from 'react';
import { Button } from "@/components/ui/button";
import Link from "next/link";
import { Plus, Search, Filter, Edit } from "lucide-react";
import { Badge } from "@/components/ui/badge";
import { useRouter } from 'next/navigation';

interface MaterialVariant {
    id: number;
    size: string | null;
    unit_price: number;
}

interface ProductModel {
    id: string; // UUID
    category: string;
    name: string;
    drawing_master_id: number | null;
    materials: MaterialVariant[];
}

interface MaterialListClientProps {
    initialModels: ProductModel[];
}

// Helper to derive shape from name
function deriveShape(name: string): string {
    const n = name.toLowerCase();
    if (n.includes('エルボ') || n.includes('elbow')) return 'エルボ';
    if (n.includes('チーズ') || n.includes('tee')) return 'チーズ';
    if (n.includes('キャップ') || n.includes('cap')) return 'キャップ';
    if (n.includes('ソケット') || n.includes('socket')) return 'ソケット';
    if (n.includes('バルブ') || n.includes('valve')) return 'バルブ';
    if (n.includes('パイプ') || n.includes('直管') || n.includes('pipe')) return 'パイプ';
    if (n.startsWith('hivp') || n.startsWith('vp')) return 'パイプ';
    return 'その他';
}

export function MaterialListClient({ initialModels }: MaterialListClientProps) {
    const router = useRouter();

    // State for Hierarchy
    const [selectedCategory, setSelectedCategory] = useState<string>('All');
    const [selectedShape, setSelectedShape] = useState<string>('All');
    const [searchQuery, setSearchQuery] = useState('');

    // 1. Available Categories
    const categories = useMemo(() => {
        const cats = new Set(initialModels.map(m => m.category).filter(Boolean));
        return ['All', ...Array.from(cats).sort()];
    }, [initialModels]);

    // 2. Available Shapes
    const shapes = useMemo(() => {
        if (selectedCategory === 'All') return [];
        const relevantModels = initialModels.filter(m => m.category === selectedCategory);
        const shapeSet = new Set(relevantModels.map(m => deriveShape(m.name)));
        const fixedOrder = ['パイプ', 'ソケット', 'エルボ', 'チーズ', 'キャップ', 'バルブ', 'その他'];
        return ['All', ...Array.from(shapeSet).sort((a, b) => {
            const ia = fixedOrder.indexOf(a);
            const ib = fixedOrder.indexOf(b);
            return (ia === -1 ? 99 : ia) - (ib === -1 ? 99 : ib);
        })];
    }, [initialModels, selectedCategory]);

    // Reset children filters
    useEffect(() => {
        setSelectedShape('All');
    }, [selectedCategory]);

    // Filter Logic
    const filteredModels = useMemo(() => {
        return initialModels.filter(model => {
            if (selectedCategory !== 'All' && model.category !== selectedCategory) return false;

            if (selectedCategory !== 'All' && selectedShape !== 'All') {
                if (deriveShape(model.name) !== selectedShape) return false;
            }

            const searchLower = searchQuery.toLowerCase();
            const matchesSearch = model.name.toLowerCase().includes(searchLower);
            return matchesSearch;
        });
    }, [initialModels, selectedCategory, selectedShape, searchQuery]);

    return (
        <div className="space-y-6">
            <div className="space-y-4 bg-gray-50/50 p-4 rounded-lg border">
                {/* Row 1: Categories */}
                <div>
                    <h3 className="text-xs font-semibold text-muted-foreground mb-2 flex items-center gap-1">
                        <Filter className="w-3 h-3" /> カテゴリ (大項目)
                    </h3>
                    <div className="flex flex-wrap gap-2">
                        {categories.map(cat => (
                            <Button
                                key={cat}
                                variant={selectedCategory === cat ? "default" : "outline"}
                                size="sm"
                                onClick={() => setSelectedCategory(cat)}
                            >
                                {cat === 'All' ? 'すべて' : cat}
                            </Button>
                        ))}
                    </div>
                </div>

                {/* Row 2: Shapes */}
                {selectedCategory !== 'All' && (
                    <div className="animate-in fade-in slide-in-from-top-2 duration-300">
                        <div className="py-2 border-t border-dashed my-2"></div>
                        <h3 className="text-xs font-semibold text-muted-foreground mb-2">形状 (中項目)</h3>
                        <div className="flex flex-wrap gap-2">
                            {shapes.map(shape => (
                                <Badge
                                    key={shape}
                                    variant={selectedShape === shape ? "default" : "outline"}
                                    className={`cursor-pointer px-3 py-1 ${selectedShape === shape ? 'bg-slate-800 text-white' : 'bg-white text-slate-700'}`}
                                    onClick={() => setSelectedShape(shape)}
                                >
                                    {shape === 'All' ? 'すべて' : shape}
                                </Badge>
                            ))}
                        </div>
                    </div>
                )}
            </div>

            {/* List */}
            <div className="border rounded-md divide-y bg-white">
                <div className="grid grid-cols-12 gap-4 p-4 bg-gray-100 font-medium text-sm text-gray-500">
                    <div className="col-span-2">カテゴリ</div>
                    <div className="col-span-4">品名 (モデル名)</div>
                    <div className="col-span-3">登録サイズ数</div>
                    <div className="col-span-3 text-right">操作</div>
                </div>

                {filteredModels.length === 0 ? (
                    <div className="p-8 text-center text-gray-500">該当する部材はありません</div>
                ) : (
                    filteredModels.map((model) => (
                        <div key={model.id} className="grid grid-cols-12 gap-4 p-4 items-center hover:bg-gray-50 transition-colors">
                            <div className="col-span-2">
                                <Badge variant="outline">{model.category}</Badge>
                            </div>
                            <div className="col-span-4 font-medium">
                                {model.name}
                            </div>
                            <div className="col-span-3 text-sm text-gray-500">
                                {model.materials?.length || 0} サイズ
                                <div className="text-xs text-gray-400 mt-1">
                                    {model.materials?.map(m => m.size).filter(Boolean).slice(0, 3).join(', ')}
                                    {(model.materials?.length || 0) > 3 ? '...' : ''}
                                </div>
                            </div>
                            <div className="col-span-3 flex justify-end gap-2">
                                <Link href={`/materials/${model.id}/edit`}>
                                    <Button variant="outline" size="sm">
                                        <Edit className="w-4 h-4 mr-1" />
                                        編集
                                    </Button>
                                </Link>
                            </div>
                        </div>
                    ))
                )}
            </div>
        </div>
    );
}

