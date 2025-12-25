
export type ShapeCommand =
    | { type: 'rect'; x: number; y: number; w: number; h: number }
    | { type: 'line'; x1: number; y1: number; x2: number; y2: number }
    | { type: 'circle'; cx: number; cy: number; r: number }
    | { type: 'path'; d: string };

export type ShapeData = {
    commands: ShapeCommand[];
};

export function renderShape(
    ctx: CanvasRenderingContext2D,
    shapeData: any,
    options: {
        width: number;
        height: number;
        scale: number;
        showGrid?: boolean;
    }
) {
    const { width, height, scale, showGrid } = options;

    // Clear
    ctx.clearRect(0, 0, width, height);

    // Background
    ctx.fillStyle = '#f8fafc'; // slate-50
    ctx.fillRect(0, 0, width, height);

    // Grid (Optional)
    if (showGrid) {
        ctx.strokeStyle = '#e2e8f0'; // slate-200
        ctx.lineWidth = 1;
        ctx.beginPath();
        // Center Lines
        ctx.moveTo(width / 2, 0); ctx.lineTo(width / 2, height);
        ctx.moveTo(0, height / 2); ctx.lineTo(width, height / 2);

        // Detailed Grid (every 10 units * scale)
        const gridSize = 10 * scale;
        // ... simplistic grid for now, just center cross is enough for v1

        ctx.stroke();
    }

    // ------------------
    // Draw Shape
    // ------------------
    if (!shapeData || !Array.isArray(shapeData.commands)) return;

    ctx.save();
    ctx.translate(width / 2, height / 2);
    ctx.scale(scale, scale);

    ctx.strokeStyle = '#0f172a'; // slate-900
    ctx.fillStyle = '#cbd5e1'; // slate-300

    ctx.lineWidth = 1.5;
    ctx.lineCap = 'round';
    ctx.lineJoin = 'round';

    (shapeData.commands as ShapeCommand[]).forEach(cmd => {
        ctx.beginPath();

        switch (cmd.type) {
            case 'rect':
                ctx.rect(cmd.x, cmd.y, cmd.w, cmd.h);
                ctx.stroke();
                break;

            case 'line':
                ctx.moveTo(cmd.x1, cmd.y1);
                ctx.lineTo(cmd.x2, cmd.y2);
                ctx.stroke();
                break;

            case 'circle':
                ctx.arc(cmd.cx, cmd.cy, cmd.r, 0, Math.PI * 2);
                ctx.stroke();
                break;

            case 'path':
                const p = new Path2D(cmd.d);
                ctx.stroke(p);
                break;
        }
    });

    ctx.restore();
}
