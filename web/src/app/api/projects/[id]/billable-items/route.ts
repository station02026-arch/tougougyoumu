import { createClient } from '@/lib/supabase/server';
import { NextResponse } from 'next/server';

export async function GET(
    request: Request,
    { params }: { params: Promise<{ id: string }> }
) {
    const supabase = await createClient();
    const { id: projectId } = await params;

    if (!projectId) {
        return NextResponse.json({ error: 'Project ID is required' }, { status: 400 });
    }

    try {
        // 1. Fetch Daily Reports (Labor & Expenses)
        const { data: reports, error: reportsError } = await supabase
            .from('daily_reports')
            .select(`
                labor_hours,
                extra_cost,
                users (
                    unit_cost
                )
            `)
            .eq('project_id', projectId);

        if (reportsError) throw reportsError;

        let laborTotal = 0;
        let totalLaborHours = 0;
        let extraTotal = 0;

        reports.forEach((report: any) => {
            const hours = Number(report.labor_hours) || 0;
            const cost = Number(report.extra_cost) || 0;
            const unitCost = report.users?.unit_cost || 3000;

            laborTotal += hours * unitCost;
            totalLaborHours += hours;
            extraTotal += cost;
        });

        const items = [];

        // Labor Item
        if (totalLaborHours > 0) {
            items.push({
                item_name: '工事費 (人工)',
                quantity: totalLaborHours,
                unit_price: 3000, // Should avg or take from config
                amount: laborTotal,
                source_type: 'labor'
            });
        }

        // Expense Item
        if (extraTotal > 0) {
            items.push({
                item_name: '諸経費・立替金',
                quantity: 1,
                unit_price: extraTotal,
                amount: extraTotal,
                source_type: 'expense'
            });
        }

        // 2. Fetch Drawings (Materials)
        const { data: drawing, error: drawingError } = await supabase
            .from('drawings')
            .select('drawing_data')
            .eq('project_id', projectId)
            .order('created_at', { ascending: false })
            .limit(1)
            .maybeSingle();

        if (drawing && drawing.drawing_data) {
            // Fetch material master prices
            const { data: materials } = await supabase
                .from('materials')
                .select('name, unit_price, category');

            const elements = drawing.drawing_data as any[];
            const counts: Record<string, number> = {};

            elements.forEach(el => {
                const key = el.type; // 'pipe', 'elbow', 'tee'
                counts[key] = (counts[key] || 0) + 1;
            });

            Object.entries(counts).forEach(([type, count]) => {
                let name = 'Unknown Material';
                let price = 0;

                // Simple mapping (Same as before)
                if (type === 'pipe') { name = 'HIVP 20mm 直管'; price = 800; }
                if (type === 'elbow') { name = 'HIVP 20mm エルボ'; price = 120; }
                if (type === 'tee') { name = 'HIVP 20mm チーズ'; price = 150; }

                // DB Lookup
                const dbMat = materials?.find(m => m.category === 'HIVP' && m.name.includes(type === 'pipe' ? '直管' : (type === 'elbow' ? 'エルボ' : 'チーズ')));
                if (dbMat) {
                    price = dbMat.unit_price;
                }

                items.push({
                    item_name: name,
                    quantity: count,
                    unit_price: price,
                    amount: count * price,
                    source_type: 'material'
                });
            });
        }
        
        return NextResponse.json({ items });

    } catch (error: any) {
        console.error('Fetch Billable Items Error:', error);
        return NextResponse.json({ error: error.message }, { status: 500 });
    }
}
