'use client';

import { useEffect, useRef } from 'react';

type DrawingElement = {
    id: string;
    type: string;
    x: number;
    y: number;
    rotation: number;
    properties: Record<string, any>;
};

type DrawingCanvasProps = {
    elements: DrawingElement[];
};

export function DrawingCanvas({ elements }: DrawingCanvasProps) {
    const canvasRef = useRef<HTMLCanvasElement>(null);

    useEffect(() => {
        const canvas = canvasRef.current;
        if (!canvas) return;

        const ctx = canvas.getContext('2d');
        if (!ctx) return;

        // Clear canvas
        ctx.clearRect(0, 0, canvas.width, canvas.height);

        // Draw grid
        drawGrid(ctx, canvas.width, canvas.height);

        // Draw elements
        if (elements.length === 0) return;

        // Calculate bounds
        let minX = Infinity, minY = Infinity;
        let maxX = -Infinity, maxY = -Infinity;

        elements.forEach(el => {
            minX = Math.min(minX, el.x);
            minY = Math.min(minY, el.y);
            maxX = Math.max(maxX, el.x);
            maxY = Math.max(maxY, el.y);
        });

        // Add padding (e.g. 100px)
        const padding = 100;
        minX -= padding;
        minY -= padding;
        maxX += padding;
        maxY += padding;

        const contentWidth = maxX - minX;
        const contentHeight = maxY - minY;

        if (contentWidth <= 0 || contentHeight <= 0) return;

        // Available canvas size
        const cWidth = canvas.width;
        const cHeight = canvas.height;

        // Scale to fit
        const scaleX = cWidth / contentWidth;
        const scaleY = cHeight / contentHeight;
        const scale = Math.min(scaleX, scaleY, 1.0); // Don't zoom in too much (max 1.0)

        // Center offset
        // If scaled content is smaller than canvas, center it using (diff / 2)
        // If it fits exactly, diff is 0.
        const finalContentW = contentWidth * scale;
        const finalContentH = contentHeight * scale;

        const offsetX = (cWidth - finalContentW) / 2;
        const offsetY = (cHeight - finalContentH) / 2;

        // Origin Shift: We need to shift everything by -minX, -minY to place top-left at 0,0
        // Then scale. Then move to offset.
        // Transform: Translate(offsetX, offsetY) -> Scale(scale) -> Translate(-minX, -minY)

        ctx.save();
        ctx.translate(offsetX, offsetY);
        ctx.scale(scale, scale);
        ctx.translate(-minX, -minY);

        elements.forEach((element) => {
            drawElement(ctx, element);
        });

        ctx.restore();
    }, [elements]);

    const drawGrid = (ctx: CanvasRenderingContext2D, width: number, height: number) => {
        ctx.strokeStyle = '#e5e7eb'; // gray-200
        ctx.lineWidth = 1;
        const gridSize = 50;

        // Draw from center out or just fit
        // Let's draw across entire canvas
        for (let x = 0; x < width; x += gridSize) {
            ctx.beginPath();
            ctx.moveTo(x, 0);
            ctx.lineTo(x, height);
            ctx.stroke();
        }

        for (let y = 0; y < height; y += gridSize) {
            ctx.beginPath();
            ctx.moveTo(0, y);
            ctx.lineTo(width, y);
            ctx.stroke();
        }
    };

    const drawElement = (ctx: CanvasRenderingContext2D, element: DrawingElement) => {
        ctx.save();
        // Translate to position (relative to center)
        ctx.translate(element.x, element.y);
        ctx.rotate((element.rotation * Math.PI) / 180);

        ctx.strokeStyle = '#000000'; // Black
        ctx.fillStyle = '#FFFFFF';   // White fill to hide overlaps
        ctx.lineWidth = 2;

        const props = element.properties || {};

        // Helper to check bend
        const getBend = () => {
            return props.bend !== undefined ? Number(props.bend) : -90;
        };

        const size = props.size || '20'; // Default size visual?

        switch (element.type) {
            case 'pipe': {
                const len = props.length ? Number(props.length) : 1000; // Default 1m in mobile pixels? 
                // Mobile default logic: halfLen = 25.0; if (length!=null) halfLen = (length/10.0)/2.0;
                // We should match this scale.
                // 1000mm length -> 100px on screen? 
                const visualLen = (len / 10.0);
                const halfLen = visualLen / 2;

                // Draw Pipe (Line or Rect?)
                // Mobile draws Line (-half, 0) to (half, 0).
                ctx.beginPath();
                ctx.moveTo(-halfLen, 0);
                ctx.lineTo(halfLen, 0);
                ctx.stroke();
                break;
            }
            case 'elbow': {
                const bend = getBend();
                const radius = 25; // Mobile constant

                // Draw L shape path
                // P0 is (-radius, 0)
                // P1 is rotated by bend
                ctx.beginPath();
                // Arc or Lines? Mobile draws lines/curves. 
                // Let's approximate with lines for visual clarity
                ctx.moveTo(-radius, 0);
                ctx.lineTo(0, 0); // Center join

                // Calculate P1
                const rad = (bend * Math.PI) / 180;
                const p1x = radius * Math.cos(rad);
                const p1y = radius * Math.sin(rad);
                ctx.lineTo(p1x, p1y);

                ctx.stroke();

                // Stop Lines
                drawStopLine(ctx, -radius, 0, 0); // At P0
                drawStopLine(ctx, p1x, p1y, bend); // At P1
                break;
            }
            case 'tee': {
                const bend = getBend();
                // Main Body: (-20, -8) to (20, 8)
                // Branch: Starts 0, goes to 20? 
                // Mobile Tee Logic is complex path union.
                // We will simulate using fill to hide overlaps.

                // 1. Draw Branch first (so Main covers it? or Union?)
                // If we want Union look, we need to draw the whole contour.
                // Or: Draw Branch, Draw Main, Fill Both?
                // Let's try drawing filled rects.

                // Branch
                ctx.save();
                ctx.rotate((bend * Math.PI) / 180);
                ctx.beginPath();
                // Branch Rect: (0, -8, 20, 16)
                ctx.rect(0, -8, 20, 16);
                ctx.fill();
                ctx.stroke();
                // Stop Line (at 15)
                // We draw stop line AFTER visual shape?
                // For Tee branch, stop line is at 15.
                ctx.restore();

                // Main Body
                ctx.beginPath();
                ctx.rect(-20, -8, 40, 16);
                ctx.fill(); // This fill might cover the branch stroke at join?
                ctx.stroke();

                // To truly merge, we'd need to stroke only the outer edge. 
                // Or: Draw Branch, Draw Main, Fill Both?
                // Simple trick: Redraw branch fill on top of main fill?
                // Visual stack: 
                // 1. Branch Fill + Stroke
                // 2. Main Fill + Stroke
                // The Main stroke will cut through branch. 
                // Ideally: Fill Branch, Fill Main (merges white). Then Stroke combined path.
                // Without complex path: 
                // Just Draw Main on top, but clip?

                // Let's stick to acceptable visual first.
                // Draw Stop Lines
                drawStopLine(ctx, -15, 0, 0);
                drawStopLine(ctx, 15, 0, 0);

                // Branch Stop Line
                ctx.save();
                ctx.rotate((bend * Math.PI) / 180);
                // Line at x=15
                ctx.beginPath();
                ctx.moveTo(15, -6);
                ctx.lineTo(15, 6);
                ctx.stroke();
                ctx.restore();
                break;
            }
            case 'socket': {
                // Rect 40x16
                ctx.beginPath();
                ctx.rect(-20, -8, 40, 16);
                ctx.fill();
                ctx.stroke();
                // Stop lines at +/- 15
                drawStopLine(ctx, -15, 0, 0);
                drawStopLine(ctx, 15, 0, 0);
                break;
            }
            case 'cap': {
                ctx.beginPath();
                ctx.arc(0, 0, 8, 0, Math.PI * 2);
                ctx.fill();
                ctx.stroke();
                break;
            }
            case 'eras_male': {
                // Eras Male (Taper)
                // Structure: Pipe (Left) - Hex/Nut (Middle) - Taper Thread (Right)

                // 1. Pipe Section (Left) -20 to -6
                ctx.beginPath();
                ctx.rect(-20, -6, 14, 12);
                ctx.fillStyle = '#FFFFFF';
                ctx.fill();
                ctx.stroke();

                // 2. Middle Block (Hex Nut) -6 to 2
                ctx.beginPath();
                ctx.rect(-6, -8, 8, 16);
                ctx.fill();
                ctx.stroke();

                // 3. Taper Thread Section (Right) 2 to 18
                ctx.beginPath();
                ctx.moveTo(2, -7);
                ctx.lineTo(18, -6);
                ctx.lineTo(18, 6);
                ctx.lineTo(2, 7);
                ctx.closePath();
                ctx.fill();
                ctx.stroke();

                // Threads (Diagonal)
                const oldW = ctx.lineWidth;
                ctx.lineWidth = 0.5;
                ctx.beginPath();
                for (let x = 4; x < 18; x += 3) {
                    ctx.moveTo(x, -6);
                    ctx.lineTo(x + 2, 6);
                }
                ctx.stroke();
                ctx.lineWidth = oldW;
                break;
            }
            case 'eras_female': {
                // Eras Female (Parallel)
                // Structure: Pipe (Left) - Hex/Nut (Middle) - Parallel Thread (Right)

                // 1. Pipe Section (Left) -20 to -6
                ctx.beginPath();
                ctx.rect(-20, -6, 14, 12);
                ctx.fillStyle = '#FFFFFF';
                ctx.fill();
                ctx.stroke();

                // 2. Middle Block (Hex Nut) -6 to 4
                ctx.beginPath();
                ctx.rect(-6, -9, 10, 18);
                ctx.fill();
                ctx.stroke();

                // 3. Parallel Thread Section (Right)
                // Start: 4. End: 16 (Length 12). Height: 14.
                ctx.beginPath();
                ctx.rect(4, -7, 12, 14);
                ctx.fill();
                ctx.stroke();
                break;
            }
            case 'eras_meter': {
                // Eras Meter
                // Structure: Pipe (Left) - Hex/Nut (Middle) - Thin Section - Parallel Thread (Right)

                // 1. Pipe Section (Left) -20 to -6
                ctx.beginPath();
                ctx.rect(-20, -6, 14, 12);
                ctx.fillStyle = '#FFFFFF';
                ctx.fill();
                ctx.stroke();

                // 2. Middle Block (Hex Nut) -6 to 4
                ctx.beginPath();
                ctx.rect(-6, -9, 10, 18);
                ctx.fill();
                ctx.stroke();

                // 3. Thin Section 4 to 10. Height 8.
                ctx.beginPath();
                ctx.rect(4, -4, 6, 8);
                ctx.fill();
                ctx.stroke();

                // 4. Parallel Thread Section 10 to 22 (Length 12). Height 14.
                ctx.beginPath();
                ctx.rect(10, -7, 12, 14);
                ctx.fill();
                ctx.stroke();
                break;
            }
            case 'meter': {
                // Water Meter
                // Center Box 30x30
                ctx.beginPath();
                ctx.rect(-15, -15, 30, 30);
                ctx.fillStyle = '#FFFFFF';
                ctx.fill();
                ctx.stroke();

                // Text 'M'
                ctx.fillStyle = '#000000';
                ctx.font = 'bold 20px sans-serif';
                ctx.textAlign = 'center';
                ctx.textBaseline = 'middle';
                ctx.fillText('M', 0, 0);

                // Threads (Parallel Male)
                // Left -25 to -15
                ctx.beginPath();
                ctx.rect(-25, -10, 10, 20);
                ctx.fillStyle = '#FFFFFF';
                ctx.fill();
                ctx.stroke();

                // Right 15 to 25
                ctx.beginPath();
                ctx.rect(15, -10, 10, 20);
                ctx.fill();
                ctx.stroke();

                // Thread Lines (Vertical)
                const oldW = ctx.lineWidth;
                ctx.lineWidth = 0.5;
                ctx.beginPath();
                for (let x = -25; x < -15; x += 3) {
                    ctx.moveTo(x, -10);
                    ctx.lineTo(x, 10);
                }
                for (let x = 15; x < 25; x += 3) {
                    ctx.moveTo(x, -10);
                    ctx.lineTo(x, 10);
                }
                ctx.stroke();
                ctx.lineWidth = oldW;
                break;
            }
            default:
                // Unknown
                ctx.strokeRect(-10, -10, 20, 20);
        }

        ctx.restore();
    };

    // Helper to draw little stop lines perpendicular to flow
    const drawStopLine = (ctx: CanvasRenderingContext2D, x: number, y: number, angleDeg: number) => {
        ctx.save();
        ctx.translate(x, y);
        ctx.rotate((angleDeg * Math.PI) / 180);
        // Vertical line (perp to x-axis)
        ctx.beginPath();
        ctx.moveTo(0, -6);
        ctx.lineTo(0, 6);
        ctx.stroke();
        ctx.restore();
    };

    return (
        <div className="border rounded-lg overflow-hidden bg-white shadow-sm">
            <canvas
                ref={canvasRef}
                width={800}
                height={600}
                className="w-full h-full block"
            />
        </div>
    );
}
