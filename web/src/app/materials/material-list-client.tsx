'use client';

import { useState, useMemo, useEffect } from 'react';
import { Button } from "@/components/ui/button";
import Link from "next/link";
import { Plus, Search, Filter } from "lucide-react";
import { Badge } from "@/components/ui/badge";

interface Material {
    id: number;
    category: string | null;
    name: string;
    size: string | null;
    unit: string | null; // Added unit
    unit_price: number;
    drawing_master_id: number | null;
}

interface MaterialListClientProps {
    initialMaterials: Material[];
}

// Helper to derive shape from name (Logic ported from mobile app)
function deriveShape(name: string): string {
    const n = name.toLowerCase();

    // Specific Shapes First
    if (n.includes('エルボ') || n.includes('elbow')) return 'エルボ';
    if (n.includes('チーズ') || n.includes('tee')) return 'チーズ';
    if (n.includes('キャップ') || n.includes('cap')) return 'キャップ';
    if (n.includes('ソケット') || n.includes('socket')) return 'ソケット';
    if (n.includes('バルブ') || n.includes('valve')) return 'バルブ';

    // Pipe Checks Last
    if (n.includes('パイプ') || n.includes('直管') || n.includes('pipe')) return 'パイプ';
    if (n.startsWith('hivp') || n.startsWith('vp')) return 'パイプ';

    return 'その他';
}

export function MaterialListClient({ initialMaterials }: MaterialListClientProps) {
    // State for Hierarchy
    const [selectedCategory, setSelectedCategory] = useState<string>('All');
    const [selectedShape, setSelectedShape] = useState<string>('All');
    const [selectedSize, setSelectedSize] = useState<string>('All');

    const [searchQuery, setSearchQuery] = useState('');

    // 1. Available Categories
    const categories = useMemo(() => {
        const cats = new Set(initialMaterials.map(m => m.category).filter(Boolean));
        return ['All', ...Array.from(cats).sort()];
    }, [initialMaterials]);

    // 2. Available Shapes (dependent on selectedCategory)
    const shapes = useMemo(() => {
        if (selectedCategory === 'All') return [];

        const relevantMaterials = initialMaterials.filter(m => m.category === selectedCategory);
        const shapeSet = new Set(relevantMaterials.map(m => deriveShape(m.name)));

        // Define fixed order or sort
        const fixedOrder = ['パイプ', 'ソケット', 'エルボ', 'チーズ', 'キャップ', 'バルブ', 'その他'];
        return ['All', ...Array.from(shapeSet).sort((a, b) => {
            const ia = fixedOrder.indexOf(a);
            const ib = fixedOrder.indexOf(b);
            return (ia === -1 ? 99 : ia) - (ib === -1 ? 99 : ib);
        })];
    }, [initialMaterials, selectedCategory]);

    // 3. Available Sizes (dependent on selectedCategory AND selectedShape)
    const sizes = useMemo(() => {
        if (selectedCategory === 'All') return [];
        if (selectedShape === 'All') return [];

        const relevantMaterials = initialMaterials.filter(m =>
            m.category === selectedCategory &&
            deriveShape(m.name) === selectedShape
        );

        const sizeSet = new Set(relevantMaterials.map(m => m.size).filter(Boolean));
        return ['All', ...Array.from(sizeSet).sort((a, b) => {
            // Try numeric sort
            const na = parseInt(a as string) || 999;
            const nb = parseInt(b as string) || 999;
            return na - nb;
        })];
    }, [initialMaterials, selectedCategory, selectedShape]);

    // Reset children filters when parent changes
    useEffect(() => {
        setSelectedShape('All');
        setSelectedSize('All');
    }, [selectedCategory]);

    useEffect(() => {
        setSelectedSize('All');
    }, [selectedShape]);


    // Filter Logic
    const filteredMaterials = useMemo(() => {
        return initialMaterials.filter(material => {
            // Hierarchy Check
            if (selectedCategory !== 'All' && material.category !== selectedCategory) return false;

            if (selectedCategory !== 'All' && selectedShape !== 'All') {
                if (deriveShape(material.name) !== selectedShape) return false;
            }

            if (selectedCategory !== 'All' && selectedShape !== 'All' && selectedSize !== 'All') {
                if (material.size !== selectedSize) return false;
            }

            // Text Search
            const searchLower = searchQuery.toLowerCase();
            const matchesSearch =
                material.name.toLowerCase().includes(searchLower) ||
                (material.size && material.size.toLowerCase().includes(searchLower));

            return matchesSearch;
        });
    }, [initialMaterials, selectedCategory, selectedShape, selectedSize, searchQuery]);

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
                                key={cat as string}
                                variant={selectedCategory === cat ? "default" : "outline"}
                                size="sm"
                                onClick={() => setSelectedCategory(cat as string)}
                                className={selectedCategory === cat ? "bg-blue-600 hover:bg-blue-700" : ""}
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
                                    key={shape as string}
                                    variant={selectedShape === shape ? "default" : "outline"}
                                    className={`cursor-pointer px-3 py-1 text-sm font-normal hover:bg-slate-100 transition-colors ${selectedShape === shape ? 'bg-slate-800 text-white hover:bg-slate-900 border-transparent' : 'bg-white text-slate-700'}`}
                                    onClick={() => setSelectedShape(shape as string)}
                                >
                                    {shape === 'All' ? 'すべて' : shape}
                                </Badge>
                            ))}
                        </div>
                    </div>
                )}

                {/* Row 3: Sizes */}
                {selectedCategory !== 'All' && selectedShape !== 'All' && (
                    <div className="animate-in fade-in slide-in-from-top-2 duration-300">
                        <div className="py-2 border-t border-dashed my-2"></div>
                        <h3 className="text-xs font-semibold text-muted-foreground mb-2">サイズ (小項目)</h3>
                        <div className="flex flex-wrap gap-2">
                            {sizes.map(size => (
                                <Badge
                                    key={size as string}
                                    variant={selectedSize === size ? "default" : "outline"}
                                    className={`cursor-pointer px-4 py-1 text-sm font-normal hover:bg-slate-100 transition-colors ${selectedSize === size ? 'bg-green-600 text-white hover:bg-green-700 border-transparent' : 'bg-white text-slate-700'}`}
                                    onClick={() => setSelectedSize(size as string)}
                                >
                                    {size === 'All' ? 'すべて' : size}
                                </Badge>
                            ))}
                        </div>
                    </div>
                )}
            </div>

            {/* Search Box - Still useful for quick jumps */}
            <div className="flex justify-end">
                <div className="relative w-full md:w-64">
                    <Search className="absolute left-2.5 top-2.5 h-4 w-4 text-muted-foreground" />
                    <input
                        type="text"
                        placeholder="品名・サイズで検索..."
                        value={searchQuery}
                        onChange={(e) => setSearchQuery(e.target.value)}
                        className="flex h-10 w-full rounded-md border border-input bg-background px-3 py-2 pl-9 text-sm focus-visible:outline-none focus-visible:ring-1 focus-visible:ring-ring"
                    />
                </div>
            </div>

            <div className="rounded-md border bg-white shadow-sm">
                <div className="relative w-full overflow-auto">
                    <table className="w-full caption-bottom text-sm">
                        <thead className="[&_tr]:border-b bg-gray-100">
                            <tr className="border-b transition-colors border-gray-200">
                                <th className="h-10 px-4 text-left align-middle font-semibold text-gray-700">カテゴリ</th>
                                <th className="h-10 px-4 text-left align-middle font-semibold text-gray-700">品名</th>
                                <th className="h-10 px-4 text-left align-middle font-semibold text-gray-700">サイズ</th>
                                <th className="h-10 px-4 text-left align-middle font-semibold text-gray-700">単位</th>
                                <th className="h-10 px-4 text-left align-middle font-semibold text-gray-700">単価</th>
                                <th className="h-10 px-4 text-right align-middle font-semibold text-gray-700">操作</th>
                            </tr>
                        </thead>
                        <tbody className="[&_tr:last-child]:border-0">
                            {filteredMaterials.map((material) => (
                                <tr key={material.id} className="border-b border-gray-100 transition-colors hover:bg-blue-50/50">
                                    <td className="p-4 align-middle text-gray-500">{material.category}</td>
                                    <td className="p-4 align-middle font-medium text-gray-900">
                                        <div className="flex items-center gap-2">
                                            <span>{material.name}</span>
                                            {/* Derive Label Check Debug */}
                                            {/* <span className="text-[10px] bg-slate-100 px-1 rounded text-slate-400">{deriveShape(material.name)}</span> */}
                                        </div>
                                    </td>
                                    <td className="p-4 align-middle text-gray-900">{material.size}</td>
                                    <td className="p-4 align-middle text-gray-900">{material.unit || '-'}</td>
                                    <td className="p-4 align-middle text-gray-900">¥{material.unit_price.toLocaleString()}</td>
                                    <td className="p-4 align-middle text-right">
                                        <div className="flex justify-end gap-2">
                                            {material.drawing_master_id ? (
                                                <Link href={`/drawing-masters/${material.drawing_master_id}/edit`}>
                                                    <Button
                                                        variant="outline"
                                                        size="sm"
                                                        className="bg-green-50 text-green-700 border-green-200 hover:bg-green-100 hover:text-green-800 h-8"
                                                    >
                                                        <span className="mr-1">✓</span>
                                                        作図編集
                                                    </Button>
                                                </Link>
                                            ) : (
                                                <Link href={`/drawing-masters/new?source_material_id=${material.id}`}>
                                                    <Button variant="outline" size="sm" className="h-8">
                                                        作図登録
                                                    </Button>
                                                </Link>
                                            )}
                                            <Link href={`/materials/${material.id}/edit`}>
                                                <Button variant="ghost" size="sm" className="h-8">
                                                    編集
                                                </Button>
                                            </Link>
                                        </div>
                                    </td>
                                </tr>
                            ))}
                        </tbody>
                    </table>
                </div>
            </div>

            {filteredMaterials.length === 0 && (
                <div className="text-center py-20 bg-gray-50 rounded-lg border border-dashed">
                    <div className="text-muted-foreground">条件に一致する材料が見つかりませんでした。</div>
                    <Button
                        variant="ghost"
                        onClick={() => {
                            setSelectedCategory('All');
                            setSearchQuery('');
                        }}
                    >
                        フィルターをリセット
                    </Button>
                </div>
            )}
        </div>
    );
}
