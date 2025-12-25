'use client';

import { useEffect, useRef, useState, MouseEvent } from 'react';

export type DrawingElement = {
    id: string;
    type: string;
    x: number;
    y: number;
    rotation: number;
    isExisting?: boolean;
    properties: Record<string, any>;
    labelX?: number;
    labelY?: number;
    labelText?: string;
    materialMasterId?: number;
};

type DrawingCanvasProps = {
    elements: DrawingElement[];
    onElementChange?: (el: DrawingElement) => void;
    editable?: boolean;
    materialMap?: Record<string, { name: string; size: string | null; display_name?: string }>;
};

export function DrawingCanvas({ elements, onElementChange, editable = false, materialMap }: DrawingCanvasProps) {
    const canvasRef = useRef<HTMLCanvasElement>(null);
    const transformRef = useRef({ scale: 1, offsetX: 0, offsetY: 0, minX: 0, minY: 0 });
    const [dragTarget, setDragTarget] = useState<string | null>(null);
    const dragStartPos = useRef<{ x: number, y: number } | null>(null);
    const elementStartPos = useRef<{ lx: number, ly: number } | null>(null);
    const [hoverTarget, setHoverTarget] = useState<string | null>(null);
    const [editingId, setEditingId] = useState<string | null>(null);
    const [editText, setEditText] = useState("");
    const [editFontSize, setEditFontSize] = useState(12);
    const [editPos, setEditPos] = useState({ left: 0, top: 0 });

    const createLabelText = (el: DrawingElement) => {
        if (el.isExisting) return '';
        if (el.labelText) return el.labelText;
        if (el.type === 'pipe') return el.properties['length']?.toString() || '1000';

        // Lookup ID: Prefer top-level, fallback to properties.material_id
        const matId = el.materialMasterId ?? el.properties['material_id'];

        if (matId && materialMap) {
            // materialMap keys are strings
            const m = materialMap[String(matId)];
            if (m) {
                const size = m.size || el.properties['size'] || '';
                const sizeStr = size ? ` ${size}` : '';

                // 1. Prefer Name (User request: "HI" prefix important)
                // if (m.display_name && m.display_name.trim()) {
                //    return `${m.display_name}${sizeStr}`.trim();
                // }

                // 2. Fallback to Name (Strip " (Default)")
                let cleanName = m.name || '';
                cleanName = cleanName.replace(/ \(Default\)/g, '').trim();
                return `${cleanName}${sizeStr}`.trim();
            }
        }

        const name = el.properties['name'] || '';
        const size = el.properties['size'] || '';
        if (!name && !size) return '';
        let cleanName = name.replace(/ \(Default\)/g, '').trim();
        return `${cleanName} ${size}`.trim();
    };

    const drawLabel = (ctx: CanvasRenderingContext2D, element: DrawingElement) => {
        const text = createLabelText(element);
        if (!text) return;

        let lx = element.labelX ?? 30;
        let ly = element.labelY ?? -30;
        const isPipe = element.type === 'pipe';
        const labelWorldX = element.x + lx;
        const labelWorldY = element.y + ly;

        ctx.save();
        if (!isPipe) {
            ctx.strokeStyle = '#000000';
            ctx.lineWidth = 1;
            ctx.lineJoin = 'round';
            ctx.beginPath();

            // --- New Bounding Box Intersection Logic ---
            const getBoundingSize = (type: string) => {
                switch (type) {
                    case 'valve':
                    case 'stop_valve': return { w: 60, h: 30 };
                    case 'shimoku': return { w: 30, h: 40 };
                    case 'socket':
                    case 'reducer': return { w: 50, h: 26 };
                    default: return { w: 40, h: 40 };
                }
            };

            const box = getBoundingSize(element.type);
            const halfW = box.w / 2;
            const halfH = box.h / 2;

            // Calculate intersection point (Center-Axis Anchor)
            // User requested: Fix X-axis to center, Flexible Y (Top/Bottom)

            const isAbove = ly < 0;

            // X is always 0 (relative to center) -> element.x
            const ix = 0;

            // Y is top edge (-halfH) or bottom edge (+halfH)
            const iy = isAbove ? -halfH : halfH;

            // Add padding (5px) outwards
            const padding = 5;
            const finalYOffset = isAbove ? iy - padding : iy + padding;

            const startX = element.x;
            const startY = element.y + finalYOffset;
            // -------------------------------------------

            ctx.moveTo(startX, startY);

            const fontSize = element.properties['fontSize'] || 15;
            const fontStyle = `bold ${fontSize}px sans-serif`;
            ctx.font = fontStyle; // Use for measurement AND drawing

            const tm = ctx.measureText(text);
            const textW = tm.width;
            const labelCenterX = lx + textW / 2;
            const isRight = labelCenterX >= 0;
            const extra = 10;
            if (isRight) {
                ctx.lineTo(labelWorldX, labelWorldY);
                ctx.lineTo(labelWorldX + textW + extra, labelWorldY);
            } else {
                ctx.lineTo(labelWorldX + textW, labelWorldY);
                ctx.lineTo(labelWorldX - extra, labelWorldY);
            }
            ctx.stroke();
        }

        // ctx.font = 'bold 12px sans-serif'; // REMOVED HARDCODED RESET
        const fontSize = element.properties['fontSize'] || 12;
        ctx.font = `bold ${fontSize}px sans-serif`; // Ensure font is set for filling too
        ctx.fillStyle = '#000000';
        if (isPipe) {
            ctx.textAlign = 'center'; ctx.textBaseline = 'middle';
            ctx.fillText(text, labelWorldX, labelWorldY);
        } else {
            ctx.textAlign = 'left'; ctx.textBaseline = 'bottom';
            ctx.fillText(text, labelWorldX, labelWorldY - 2);
        }

        if (editable && (dragTarget === element.id || hoverTarget === element.id)) {
            const tm = ctx.measureText(text);
            const w = tm.width + (isPipe ? 10 : 0);
            const h = 14;
            ctx.strokeStyle = 'rgba(0,100,255, 0.5)';
            ctx.lineWidth = 1;
            if (isPipe) {
                ctx.strokeRect(labelWorldX - w / 2, labelWorldY - h / 2, w, h);
            } else {
                ctx.strokeRect(labelWorldX, labelWorldY - h - 2, w, h + 2);
            }
        }
        ctx.restore();
    };

    const render = () => {
        const canvas = canvasRef.current;
        if (!canvas) return;
        const ctx = canvas.getContext('2d');
        if (!ctx) return;
        ctx.clearRect(0, 0, canvas.width, canvas.height);
        drawGrid(ctx, canvas.width, canvas.height);
        if (elements.length === 0) return;

        let minX = Infinity, minY = Infinity;
        let maxX = -Infinity, maxY = -Infinity;
        elements.forEach(el => {
            if (el.type === 'pipe') {
                const len = el.properties['length'] ? Number(el.properties['length']) : 1000;
                const halfLen = (len / 10.0) / 2;
                const rad = (el.rotation * Math.PI) / 180;
                const cos = Math.cos(rad); const sin = Math.sin(rad);
                const p1x = el.x + (-halfLen * cos); const p1y = el.y + (-halfLen * sin);
                const p2x = el.x + (halfLen * cos); const p2y = el.y + (halfLen * sin);
                const r = 5;
                minX = Math.min(minX, p1x - r, p2x - r); minY = Math.min(minY, p1y - r, p2y - r);
                maxX = Math.max(maxX, p1x + r, p2x + r); maxY = Math.max(maxY, p1y + r, p2y + r);
            } else {
                const r = 30;
                minX = Math.min(minX, el.x - r); minY = Math.min(minY, el.y - r);
                maxX = Math.max(maxX, el.x + r); maxY = Math.max(maxY, el.y + r);
            }
            if (!el.isExisting) {
                const lx = el.x + (el.labelX ?? 30);
                const ly = el.y + (el.labelY ?? -30);
                const lW = 80; const lH = 20;
                minX = Math.min(minX, lx - lW / 2); minY = Math.min(minY, ly - lH);
                maxX = Math.max(maxX, lx + lW / 2); maxY = Math.max(maxY, ly + lH);
            }
        });

        const padding = 10;
        minX -= padding; minY -= padding; maxX += padding; maxY += padding;
        const contentW = maxX - minX; const contentH = maxY - minY;
        if (contentW <= 0) return;

        const cWidth = canvas.width; const cHeight = canvas.height;
        const scale = Math.min(cWidth / contentW, cHeight / contentH, 10.0);
        const finalW = contentW * scale; const finalH = contentH * scale;
        const offsetX = (cWidth - finalW) / 2; const offsetY = (cHeight - finalH) / 2;

        transformRef.current = { scale, offsetX, offsetY, minX, minY };

        ctx.save();
        ctx.translate(offsetX, offsetY);
        ctx.scale(scale, scale);
        ctx.translate(-minX, -minY);

        const sorted = [...elements].sort((a, b) => {
            if (a.isExisting && !b.isExisting) return -1;
            if (!a.isExisting && b.isExisting) return 1;
            return 0;
        });
        sorted.forEach(el => drawElement(ctx, el, elements));
        sorted.forEach(el => drawLabel(ctx, el));
        ctx.restore();
    };

    useEffect(() => { render(); }, [elements, dragTarget, hoverTarget, materialMap]);

    const getHitLabel = (mx: number, my: number) => {
        if (!canvasRef.current) return null;
        const ctx = canvasRef.current.getContext('2d');
        if (!ctx) return null;
        const { scale, offsetX, offsetY, minX, minY } = transformRef.current;
        const worldX = (mx - offsetX) / scale + minX;
        const worldY = (my - offsetY) / scale + minY;

        for (let i = elements.length - 1; i >= 0; i--) {
            const el = elements[i];
            if (el.isExisting) continue;
            const text = createLabelText(el);
            if (!text) continue;
            const lx = el.labelX ?? 30; const ly = el.labelY ?? -30;
            const isPipe = el.type === 'pipe';
            const labelWorldX = el.x + lx; const labelWorldY = el.y + ly;
            ctx.font = 'bold 12px sans-serif';
            const tm = ctx.measureText(text);
            const w = tm.width + (isPipe ? 10 : 0); const h = 16;
            let boxX, boxY, boxW, boxH;
            if (isPipe) { boxX = labelWorldX - w / 2; boxW = w; boxY = labelWorldY - h / 2; boxH = h; }
            else { boxX = labelWorldX; boxW = w; boxY = labelWorldY - h; boxH = h; }
            const pad = 5;
            if (worldX >= boxX - pad && worldX <= boxX + boxW + pad &&
                worldY >= boxY - pad && worldY <= boxY + boxH + pad) return el.id;
        }
        return null;
    };

    const handleMouseDown = (e: MouseEvent) => {
        if (!editable) return;
        const rect = canvasRef.current!.getBoundingClientRect();
        const scaleX = canvasRef.current!.width / rect.width;
        const scaleY = canvasRef.current!.height / rect.height;
        const mx = (e.clientX - rect.left) * scaleX;
        const my = (e.clientY - rect.top) * scaleY;
        const hitId = getHitLabel(mx, my);
        if (hitId) {
            setDragTarget(hitId);
            dragStartPos.current = { x: mx, y: my };
            const el = elements.find(e => e.id === hitId)!;
            elementStartPos.current = { lx: el.labelX ?? 30, ly: el.labelY ?? -30 };
        }
    };
    const handleMouseMove = (e: MouseEvent) => {
        if (!editable) return;
        const rect = canvasRef.current!.getBoundingClientRect();
        const scaleX = canvasRef.current!.width / rect.width;
        const scaleY = canvasRef.current!.height / rect.height;
        const mx = (e.clientX - rect.left) * scaleX;
        const my = (e.clientY - rect.top) * scaleY;
        if (dragTarget && dragStartPos.current && elementStartPos.current && onElementChange) {
            const { scale } = transformRef.current;
            const dx = (mx - dragStartPos.current.x) / scale;
            const dy = (my - dragStartPos.current.y) / scale;
            const newLx = elementStartPos.current.lx + dx;
            const newLy = elementStartPos.current.ly + dy;
            const el = elements.find(e => e.id === dragTarget);
            if (el) onElementChange({ ...el, labelX: newLx, labelY: newLy });
        } else {
            const hit = getHitLabel(mx, my);
            setHoverTarget(hit);
            canvasRef.current!.style.cursor = hit ? 'move' : 'default';
        }
    };
    const handleMouseUp = () => { setDragTarget(null); dragStartPos.current = null; };
    const handleDoubleClick = (e: MouseEvent) => {
        if (!editable) return;
        const rect = canvasRef.current!.getBoundingClientRect();
        const scaleX = canvasRef.current!.width / rect.width;
        const scaleY = canvasRef.current!.height / rect.height;
        const mx = (e.clientX - rect.left) * scaleX;
        const my = (e.clientY - rect.top) * scaleY;
        const hitId = getHitLabel(mx, my);
        if (hitId) {
            const el = elements.find(e => e.id === hitId)!;
            const text = createLabelText(el);
            setEditingId(hitId);
            setEditText(text);
            setEditPos({ left: e.clientX - rect.left, top: e.clientY - rect.top });
        }
    };
    const handleTextSave = () => {
        if (editingId && onElementChange) {
            const el = elements.find(e => e.id === editingId);
            if (el) onElementChange({ ...el, labelText: editText });
        }
        setEditingId(null);
    };
    const drawGrid = (ctx: CanvasRenderingContext2D, width: number, height: number) => {
        ctx.strokeStyle = '#f3f4f6'; ctx.lineWidth = 1;
        const gridSize = 50;
        for (let x = 0; x < width; x += gridSize) { ctx.beginPath(); ctx.moveTo(x, 0); ctx.lineTo(x, height); ctx.stroke(); }
        for (let y = 0; y < height; y += gridSize) { ctx.beginPath(); ctx.moveTo(0, y); ctx.lineTo(width, y); ctx.stroke(); }
    };

    const drawElement = (ctx: CanvasRenderingContext2D, element: DrawingElement, allElements: DrawingElement[]) => {
        ctx.save();
        ctx.translate(element.x, element.y);
        ctx.rotate((element.rotation * Math.PI) / 180);

        const isExisting = element.isExisting;
        const mainColor = isExisting ? '#3b82f6' : '#ef4444';

        ctx.strokeStyle = mainColor;
        ctx.fillStyle = '#FFFFFF';
        ctx.lineWidth = 3;

        const props = element.properties || {};
        const getBend = () => props.bend !== undefined ? Number(props.bend) : -90;

        switch (element.type) {
            case 'pipe': {
                const len = props.length ? Number(props.length) : 1000;
                const halfLen = (len / 10.0) / 2;
                ctx.beginPath(); ctx.moveTo(-halfLen, -5); ctx.lineTo(halfLen, -5); ctx.moveTo(-halfLen, 5); ctx.lineTo(halfLen, 5); ctx.stroke();
                break;
            }
            case 'elbow': {
                const bend = getBend();
                const rad = (bend * Math.PI) / 180;
                const radius = 25;

                // P1 Tip
                const p1x = radius * Math.cos(rad);
                const p1y = radius * Math.sin(rad);
                // Normal (-sin, cos)
                const nx = -Math.sin(rad);
                const ny = Math.cos(rad);

                const p1Ux = p1x + nx * -8;
                const p1Uy = p1y + ny * -8;
                const p1Lx = p1x + nx * 8;
                const p1Ly = p1y + ny * 8;

                let cUx, cUy, cLx, cLy;
                const sinRad = Math.sin(rad);
                const isStraight = Math.abs(sinRad) < 0.1;

                if (isStraight) {
                    cUx = -25; cUy = -8; cLx = -25; cLy = 8;
                } else {
                    const kU = (-8 - p1Uy) / sinRad;
                    cUx = p1Ux + kU * Math.cos(rad);
                    cUy = -8;
                    const kL = (8 - p1Ly) / sinRad;
                    cLx = p1Lx + kL * Math.cos(rad);
                    cLy = 8;
                }

                // Rounding Logic
                const bNorm = ((bend % 360) + 360) % 360;
                let absDeg = bNorm > 180 ? 360 - bNorm : bNorm;
                const useRounding = absDeg > 110 && absDeg < 170;

                ctx.beginPath();
                ctx.moveTo(-25, -8);

                if (!isStraight && useRounding) {
                    // Upper Chamfer
                    const v0x = cUx - (-25); const v0y = cUy - (-8);
                    const len0 = Math.sqrt(v0x * v0x + v0y * v0y);
                    const t0 = (len0 - 8.0) / len0;
                    const startX = -25 + v0x * t0; const startY = -8 + v0y * t0;

                    const v1x = cUx - p1Ux; const v1y = cUy - p1Uy;
                    const len1 = Math.sqrt(v1x * v1x + v1y * v1y);
                    const t1 = (len1 - 8.0) / len1;
                    const endX = p1Ux + v1x * t1; const endY = p1Uy + v1y * t1;

                    if (len0 > 10 && len1 > 10) {
                        ctx.lineTo(startX, startY);
                        ctx.quadraticCurveTo(cUx, cUy, endX, endY);
                        ctx.lineTo(p1Ux, p1Uy);
                    } else {
                        ctx.lineTo(cUx, cUy); ctx.lineTo(p1Ux, p1Uy);
                    }
                } else {
                    ctx.lineTo(cUx, cUy); ctx.lineTo(p1Ux, p1Uy);
                }

                ctx.lineTo(p1Lx, p1Ly);

                if (!isStraight && useRounding) {
                    // Lower Chamfer
                    const v1x = cLx - p1Lx; const v1y = cLy - p1Ly;
                    const len1 = Math.sqrt(v1x * v1x + v1y * v1y);
                    const t1 = (len1 - 8.0) / len1;
                    const startX = p1Lx + v1x * t1; const startY = p1Ly + v1y * t1;

                    const v0x = cLx - (-25); const v0y = cLy - 8;
                    const len0 = Math.sqrt(v0x * v0x + v0y * v0y);
                    const t0 = (len0 - 8.0) / len0;
                    const endX = -25 + v0x * t0; const endY = 8 + v0y * t0;

                    if (len0 > 10 && len1 > 10) {
                        ctx.lineTo(startX, startY);
                        ctx.quadraticCurveTo(cLx, cLy, endX, endY);
                        ctx.lineTo(-25, 8);
                    } else {
                        ctx.lineTo(cLx, cLy); ctx.lineTo(-25, 8);
                    }
                } else {
                    ctx.lineTo(cLx, cLy); ctx.lineTo(-25, 8);
                }
                ctx.closePath();

                ctx.fill(); ctx.stroke();

                // Entry Stop Line
                ctx.beginPath(); ctx.moveTo(-20, -8); ctx.lineTo(-20, 8); ctx.stroke();
                // Exit Stop Line
                const stopDist = 20;
                const sCx = stopDist * Math.cos(rad); const sCy = stopDist * Math.sin(rad);
                const sUx = sCx + nx * -8; const sUy = sCy + ny * -8;
                const sLx = sCx + nx * 8; const sLy = sCy + ny * 8;
                ctx.beginPath(); ctx.moveTo(sUx, sUy); ctx.lineTo(sLx, sLy); ctx.stroke();
                break;
            }
            case 'tee': {
                const bend = getBend(); const rad = (bend * Math.PI) / 180;

                // Draw paths directly to simulate union
                // Main Body: Rect(-20, -8, 40, 16)
                // Branch: Rect(0, -8, 20, 16) rotated by rad
                // Canvas 2D doesn't have path union easily.
                // We draw them separately but filled first to hide seams?
                // Or just draw on top.
                // Mobile uses Path.combine(union).
                // Here we just draw Main, then Branch.

                // Main
                ctx.beginPath(); ctx.rect(-20, -8, 40, 16); ctx.fill();
                ctx.beginPath(); ctx.rect(-20, -8, 40, 16); ctx.stroke();

                // Branch
                ctx.save();
                ctx.rotate(rad);
                ctx.beginPath(); ctx.rect(0, -8, 20, 16);
                // Fill white to cover main stroke
                ctx.fillStyle = '#FFFFFF'; ctx.fill();
                // We need to stroke only the outline?
                // Just stroke the rect for now, might have internal lines.
                ctx.beginPath(); ctx.rect(0, -8, 20, 16); ctx.stroke();

                // Re-Fill Main Center to hide Branch internal lines if needed
                // Actually simplified: Draw Fill for Main, Fill for Branch. Then Stroke entire envelope?
                // Too complex for now. The previous implementation was:
                // Main Rect + Branch Rect.
                // Let's stick to simple rects but ensure they look connected.
                ctx.restore();

                // Stop Lines
                ctx.beginPath(); ctx.moveTo(-15, -8); ctx.lineTo(-15, 8); ctx.stroke();
                ctx.beginPath(); ctx.moveTo(15, -8); ctx.lineTo(15, 8); ctx.stroke();
                ctx.save(); ctx.rotate(rad);
                ctx.beginPath(); ctx.moveTo(15, -8); ctx.lineTo(15, 8); ctx.stroke();
                ctx.restore();
                break;
            }
            case 'socket':
            case 'reducing_socket': {
                ctx.beginPath(); ctx.rect(-20, -8, 40, 16); ctx.fill(); ctx.stroke();
                ctx.beginPath(); ctx.moveTo(-15, -8); ctx.lineTo(-15, 8); ctx.stroke();
                ctx.beginPath(); ctx.moveTo(15, -8); ctx.lineTo(15, 8); ctx.stroke();
                break;
            }
            case 'cap': { ctx.beginPath(); ctx.arc(0, 0, 8, 0, Math.PI * 2); ctx.fill(); ctx.stroke(); break; }
            case 'shimoku': {
                // Pipe part (-20, -6, 14, 12)
                // Female part (-6, -7, 12, 14)
                ctx.beginPath(); ctx.rect(-20, -6, 14, 12); ctx.fill(); ctx.stroke();
                ctx.beginPath(); ctx.rect(-6, -7, 12, 14); ctx.fill(); ctx.stroke();
                break;
            }
            case 'eras_male': {
                // Pipe (-20, -6, 14, 12)
                ctx.beginPath(); ctx.rect(-20, -6, 14, 12); ctx.fill(); ctx.stroke();
                // Hex (-6, -9, 10, 18)
                ctx.beginPath(); ctx.rect(-6, -9, 10, 18); ctx.fill(); ctx.stroke();
                // Thread Taper (4->18)
                ctx.beginPath();
                ctx.moveTo(4, -7); ctx.lineTo(18, -6); ctx.lineTo(18, 6); ctx.lineTo(4, 7);
                ctx.closePath(); ctx.fill(); ctx.stroke();

                // Threads
                const oldW = ctx.lineWidth; ctx.lineWidth = 0.5; ctx.strokeStyle = 'black';
                ctx.beginPath();
                for (let x = 6; x < 18; x += 3) { ctx.moveTo(x, -6); ctx.lineTo(x + 2, 6); }
                ctx.stroke(); ctx.lineWidth = oldW; ctx.strokeStyle = mainColor;
                break;
            }
            case 'eras_female': {
                // Pipe (-20, -6, 14, 12)
                ctx.beginPath(); ctx.rect(-20, -6, 14, 12); ctx.fill(); ctx.stroke();
                // Nut (-6, -9, 10, 18)
                ctx.beginPath(); ctx.rect(-6, -9, 10, 18); ctx.fill(); ctx.stroke();
                // Thread (4, -7, 12, 14) // End=16
                ctx.fillStyle = 'white';
                ctx.fillRect(4, -7, 12, 14);
                ctx.strokeRect(4, -7, 12, 14);
                break;
            }
            case 'eras_meter': {
                // Pipe (-20, -6, 14, 12)
                ctx.beginPath(); ctx.rect(-20, -6, 14, 12); ctx.fill(); ctx.stroke();
                // Nut (-6, -9, 10, 18)
                ctx.beginPath(); ctx.rect(-6, -9, 10, 18); ctx.fill(); ctx.stroke();
                // Thin (4, -4, 6, 8)
                ctx.beginPath(); ctx.rect(4, -4, 6, 8); ctx.fill(); ctx.stroke();
                // Thread (10, -7, 12, 14)
                ctx.fillStyle = 'white';
                ctx.fillRect(10, -7, 12, 14);
                ctx.strokeRect(10, -7, 12, 14);
                break;
            }
            case 'eras_all': {
                ctx.beginPath(); ctx.arc(0, 0, 15, 0, Math.PI * 2); ctx.stroke();
                ctx.setLineDash([2, 2]); ctx.beginPath(); ctx.moveTo(-15, 0); ctx.lineTo(15, 0); ctx.moveTo(0, -15); ctx.lineTo(0, 15); ctx.stroke(); ctx.setLineDash([]);
                break;
            }
            case 'mc_union': {
                const centerW = 22, centerH = 14; const capW = 10, capH = 18;
                ctx.fillStyle = 'white'; ctx.fillRect(-centerW / 2, -centerH / 2, centerW, centerH); ctx.fillRect(-21, -capH / 2, capW, capH); ctx.fillRect(11, -capH / 2, capW, capH);
                ctx.strokeStyle = mainColor; ctx.strokeRect(-centerW / 2, -centerH / 2, centerW, centerH); ctx.strokeRect(-21, -capH / 2, capW, capH); ctx.strokeRect(11, -capH / 2, capW, capH);
                break;
            }
            case 'meter': {
                const dt = (tx: number) => {
                    // Simple check proximity to decide connection look?
                    // Hardcoded connection look similar to Mobile
                    ctx.beginPath(); ctx.moveTo(tx, -7); ctx.lineTo(tx + (tx > 0 ? 10 : -10), -7); ctx.lineTo(tx + (tx > 0 ? 10 : -10), 7); ctx.lineTo(tx, 7); ctx.lineTo(tx, -7); ctx.stroke();
                };
                ctx.beginPath(); ctx.rect(-15, -15, 30, 30); ctx.fill(); ctx.stroke();
                ctx.save();
                let absRot = (element.rotation % 360 + 360) % 360; if (absRot > 90 && absRot < 270) ctx.rotate(Math.PI);
                ctx.fillStyle = mainColor; ctx.font = 'bold 20px sans-serif'; ctx.textAlign = 'center'; ctx.textBaseline = 'middle'; ctx.fillText('M', 0, 0);
                ctx.restore();
                dt(-15); dt(15);
                break;
            }
            case 'valve':
            case 'stop_valve': {
                // Helper for connectivity check
                const checkConnectivity = (el: DrawingElement, tipL: { x: number, y: number }, tipR: { x: number, y: number }) => {
                    let hideLeft = false;
                    let hideRight = false;
                    for (const other of elements) {
                        if (other.id === el.id) continue;
                        const distL = Math.sqrt(Math.pow(other.x - tipL.x, 2) + Math.pow(other.y - tipL.y, 2));
                        const distR = Math.sqrt(Math.pow(other.x - tipR.x, 2) + Math.pow(other.y - tipR.y, 2));
                        if (distL < 30) hideLeft = true;
                        if (distR < 30) hideRight = true;
                    }
                    return { hideLeft, hideRight };
                };

                const rotateVec = (x: number, y: number, rot: number) => {
                    const rad = rot * Math.PI / 180;
                    return {
                        x: element.x + (x * Math.cos(rad) - y * Math.sin(rad)),
                        y: element.y + (x * Math.sin(rad) + y * Math.cos(rad))
                    };
                };

                // Check connectivity
                const tipL = rotateVec(-25, 0, element.rotation);
                const tipR = rotateVec(25, 0, element.rotation);
                const { hideLeft, hideRight } = checkConnectivity(element, tipL, tipR);

                // Common Geometry
                const rLeftThread = { x: -25, y: -7, w: 10, h: 14 };
                const rLeftNeck = { x: -15, y: -4, w: 2, h: 8 };
                const rRightNeck = { x: 13, y: -4, w: 2, h: 8 };
                const rRightSimple = { x: 13, y: -4, w: 6, h: 8 }; // For 'valve'
                const rRightBox = { x: 19, y: -7, w: 12, h: 14 }; // For 'valve'
                const rRightThread = { x: 15, y: -7, w: 10, h: 14 }; // For 'stop_valve'

                const isStop = element.type === 'stop_valve';

                // Fill White
                ctx.fillStyle = 'white';
                ctx.beginPath(); ctx.arc(0, 0, 13, 0, Math.PI * 2); ctx.fill();
                ctx.fillRect(rLeftThread.x, rLeftThread.y, rLeftThread.w, rLeftThread.h);
                ctx.fillRect(rLeftNeck.x, rLeftNeck.y, rLeftNeck.w, rLeftNeck.h);

                if (isStop) {
                    ctx.fillRect(rRightNeck.x, rRightNeck.y, rRightNeck.w, rRightNeck.h);
                    ctx.fillRect(rRightThread.x, rRightThread.y, rRightThread.w, rRightThread.h);
                } else {
                    // Normal Valve Right Side
                    ctx.fillRect(rRightSimple.x, rRightSimple.y, rRightSimple.w, rRightSimple.h);
                    ctx.fillRect(rRightBox.x, rRightBox.y, rRightBox.w, rRightBox.h);
                }

                ctx.strokeStyle = mainColor;
                ctx.lineWidth = 3;

                // Left Connection
                if (hideLeft) {
                    // Draw ']'
                    ctx.beginPath();
                    ctx.moveTo(rLeftThread.x, rLeftThread.y);
                    ctx.lineTo(rLeftThread.x + rLeftThread.w, rLeftThread.y); // Top
                    ctx.moveTo(rLeftThread.x, rLeftThread.y + rLeftThread.h);
                    ctx.lineTo(rLeftThread.x + rLeftThread.w, rLeftThread.y + rLeftThread.h); // Bottom
                    ctx.moveTo(rLeftThread.x + rLeftThread.w, rLeftThread.y);
                    ctx.lineTo(rLeftThread.x + rLeftThread.w, rLeftThread.y + rLeftThread.h); // Right (Neck Side)
                    ctx.stroke();
                } else {
                    ctx.strokeRect(rLeftThread.x, rLeftThread.y, rLeftThread.w, rLeftThread.h);
                    // Threads
                    const oldW = ctx.lineWidth; ctx.lineWidth = 0.5; ctx.beginPath();
                    for (let lx = -25; lx < -15; lx += 3) { ctx.moveTo(lx, -7); ctx.lineTo(lx, 7); }
                    ctx.stroke(); ctx.lineWidth = oldW;
                }

                // Center
                ctx.beginPath(); ctx.arc(0, 0, 13, 0, Math.PI * 2); ctx.stroke();
                ctx.beginPath(); ctx.moveTo(-9, -9); ctx.lineTo(9, 9); ctx.moveTo(-9, 9); ctx.lineTo(9, -9); ctx.stroke();

                if (isStop) {
                    // Right Connection (Thread)
                    ctx.strokeRect(rRightNeck.x, rRightNeck.y, rRightNeck.w, rRightNeck.h);
                    if (hideRight) {
                        ctx.beginPath();
                        ctx.moveTo(rRightThread.x, rRightThread.y);
                        ctx.lineTo(rRightThread.x + rRightThread.w, rRightThread.y);
                        ctx.moveTo(rRightThread.x, rRightThread.y + rRightThread.h);
                        ctx.lineTo(rRightThread.x + rRightThread.w, rRightThread.y + rRightThread.h);
                        ctx.moveTo(rRightThread.x, rRightThread.y);
                        ctx.lineTo(rRightThread.x, rRightThread.y + rRightThread.h); // Left (Neck Side)
                        ctx.stroke();
                    } else {
                        ctx.strokeRect(rRightThread.x, rRightThread.y, rRightThread.w, rRightThread.h);
                        const oldW = ctx.lineWidth; ctx.lineWidth = 0.5; ctx.beginPath();
                        for (let x = 15; x < 25; x += 3) { ctx.moveTo(x, -7); ctx.lineTo(x, 7); }
                        ctx.stroke(); ctx.lineWidth = oldW;
                    }
                    // Left Neck
                    ctx.strokeRect(rLeftNeck.x, rLeftNeck.y, rLeftNeck.w, rLeftNeck.h);
                } else { // Valve (Right)
                    ctx.strokeRect(rRightSimple.x, rRightSimple.y, rRightSimple.w, rRightSimple.h);
                    ctx.strokeRect(rRightBox.x, rRightBox.y, rRightBox.w, rRightBox.h);
                }
                break;
            }
            case 'eras_meter': {
                // Helper for connectivity check (inline reused? No, scope is block, define again or lift up)
                // Just define it again for safety/simplicity
                const checkConnectivity = (el: DrawingElement, tipL: { x: number, y: number }, tipR: { x: number, y: number }) => {
                    let hideLeft = false;
                    let hideRight = false;
                    for (const other of elements) {
                        if (other.id === el.id) continue;
                        const distL = Math.sqrt(Math.pow(other.x - tipL.x, 2) + Math.pow(other.y - tipL.y, 2));
                        const distR = Math.sqrt(Math.pow(other.x - tipR.x, 2) + Math.pow(other.y - tipR.y, 2));
                        if (distL < 30) hideLeft = true;
                        if (distR < 30) hideRight = true;
                    }
                    return { hideLeft, hideRight };
                };
                const rotateVec = (x: number, y: number, rot: number) => {
                    const rad = rot * Math.PI / 180;
                    return {
                        x: element.x + (x * Math.cos(rad) - y * Math.sin(rad)),
                        y: element.y + (x * Math.sin(rad) + y * Math.cos(rad))
                    };
                };

                // Check connectivity (Right Thread)
                const tipThread = rotateVec(22, 0, element.rotation);
                const { hideRight: hideThread } = checkConnectivity(element, { x: 0, y: 0 }, tipThread);


                // Pipe (-20, -6, 14, 12)
                ctx.fillStyle = 'white'; ctx.fillRect(-20, -6, 14, 12); ctx.strokeRect(-20, -6, 14, 12);
                // Nut (-6, -9, 10, 18)
                ctx.fillStyle = 'white'; ctx.fillRect(-6, -9, 10, 18); ctx.strokeRect(-6, -9, 10, 18);
                // Thin (4, -4, 6, 8)
                ctx.fillStyle = 'white'; ctx.fillRect(4, -4, 6, 8); ctx.strokeRect(4, -4, 6, 8);

                // Thread (10, -7, 12, 14)
                ctx.fillStyle = 'white'; ctx.fillRect(10, -7, 12, 14);

                if (hideThread) {
                    // Draw Open Box '['
                    ctx.beginPath();
                    ctx.moveTo(10, -7); ctx.lineTo(22, -7);
                    ctx.moveTo(10, 7); ctx.lineTo(22, 7);
                    ctx.moveTo(10, -7); ctx.lineTo(10, 7);
                    ctx.stroke();
                } else {
                    ctx.strokeRect(10, -7, 12, 14);
                }
                break;
            }
            default:
                ctx.strokeRect(-10, -10, 20, 20);
        }
        ctx.restore();
    };

    return (
        <div className="border rounded-lg overflow-hidden bg-white shadow-sm relative w-full h-full">
            <canvas
                ref={canvasRef}
                width={800}
                height={600}
                className="w-full h-full block touch-none"
                onMouseDown={handleMouseDown}
                onMouseMove={handleMouseMove}
                onMouseUp={handleMouseUp}
                onMouseLeave={handleMouseUp}
                onDoubleClick={handleDoubleClick}
            />
            {editingId && (
                <div
                    className="absolute bg-white border shadow p-2 rounded z-10"
                    style={{ left: editPos.left, top: editPos.top }}
                >
                    <div className="flex gap-2 mb-2">
                        <input
                            type="text"
                            value={editText}
                            onChange={e => setEditText(e.target.value)}
                            className="border rounded px-2 py-1 text-sm w-40"
                            autoFocus
                            onKeyDown={e => { if (e.key === 'Enter') handleTextSave(); }}
                        />
                        < input
                            type="number"
                            value={editFontSize}
                            onChange={e => setEditFontSize(Number(e.target.value))}
                            className="w-16 border rounded px-1 text-sm"
                            min={8} max={40}
                        />
                    </div >
                    <div className="flex justify-end gap-2 text-xs">
                        <button onClick={() => setEditingId(null)} className="text-gray-500">Cancel</button>
                        <button onClick={handleTextSave} className="bg-blue-500 text-white px-2 py-1 rounded">Save</button>
                    </div>
                </div >
            )}
        </div >
    );
}
