'use client';

import { useEffect, useRef } from 'react';
import { renderShape } from '@/lib/shape-renderer';

interface ShapePreviewProps {
    shapeData: any;
    width?: number;
    height?: number;
    scale?: number;
}

export function ShapePreview({ shapeData, width = 200, height = 200, scale = 3.0 }: ShapePreviewProps) {
    const canvasRef = useRef<HTMLCanvasElement>(null);

    useEffect(() => {
        const canvas = canvasRef.current;
        if (!canvas) return;

        const ctx = canvas.getContext('2d');
        if (!ctx) return;

        renderShape(ctx, shapeData, { width, height, scale, showGrid: true });

    }, [shapeData, width, height, scale]);

    return (
        <canvas
            ref={canvasRef}
            width={width}
            height={height}
            className="border rounded bg-slate-50 shadow-sm"
        />
    );
}
