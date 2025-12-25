import { createClient } from '@/lib/supabase/server';
import { NextResponse } from 'next/server';

export async function POST(request: Request) {
    const supabase = await createClient();

    try {
        const json = await request.json();
        const { projectId } = json;

        if (!projectId) {
            return NextResponse.json({ error: 'Project ID is required' }, { status: 400 });
        }

        // 1. Fetch Project Info
        const { data: project, error: projectError } = await supabase
            .from('projects')
            .select('name')
            .eq('id', projectId)
            .single();

        if (projectError) throw projectError;

        // 2. Calculate Labor & Extra Costs from Daily Reports
        // * In a real app, we would filter by month or status (unbilled)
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
        let extraTotal = 0;
        let laborDetails: any[] = [];

        // Group labor by person or just sum it up? Let's verify simple sum for now.
        // For the invoice item, we might want "Labor Cost (Total)" or distinct lines.
        // Let's do a single line for Labor and single for Extra for simplicity, 
        // or maybe breakdown if needed. Let's do single lines.

        let totalLaborHours = 0;

        reports.forEach((report: any) => {
            const hours = Number(report.labor_hours) || 0;
            const cost = Number(report.extra_cost) || 0;
            const unitCost = report.users?.unit_cost || 3000; // Default fallback

            laborTotal += hours * unitCost;
            totalLaborHours += hours;
            extraTotal += cost;
        });

        // 3. Calculate Material Costs from Drawings
        const { data: drawing, error: drawingError } = await supabase
            .from('drawings')
            .select('drawing_data')
            .eq('project_id', projectId)
            .order('created_at', { ascending: false })
            .limit(1)
            .single();

        let materialItems: any[] = [];

        // Simplification: We assume the drawing data matches our keys
        // We need to fetch unit prices from materials table ideally, 
        // but for this MVP we might hardcode or fetch common ones.

        // Let's fetch basic materials to map
        const { data: materials } = await supabase
            .from('materials')
            .select('name, unit_price, category, unit');

        if (drawing && drawing.drawing_data) {
            const elements = drawing.drawing_data as any[];
            const counts: Record<string, number> = {};
            const pipeLengths: Record<string, number> = {}; // Track total length per pipe type

            elements.forEach(el => {
                // [Exclusion] Water Meters (量水器) are not billed
                if (el.properties?.category === '量水器' || el.type === 'meter' || el.properties?.name?.includes('量水器')) {
                    return;
                }

                // [Exclusion] Existing Pipes (Renovation Base)
                // Flutter 'isExisting' field maps to JSON key 'isExisting' or 'is_existing' depending on config.
                // Default Freezed uses camelCase.
                if (el.isExisting === true || el.properties?.isExisting === true) {
                    return;
                }

                // If it's a pipe, we sum length
                if (el.type === 'pipe') {
                    // Default length in mobile is 1000.0 (mm)
                    const len = Number(el.properties?.length) || 1000;
                    // Group by name or just 'pipe'?
                    // User might use different pipe types (VP/HIVP). 
                    // Ideally we group by material ID or name. 
                    // For now, let's try to group by the 'name' property if available, 
                    // otherwise generic 'pipe'.
                    const name = el.properties?.name || 'pipe';
                    pipeLengths[name] = (pipeLengths[name] || 0) + len;
                } else {
                    // For fittings, we count
                    const key = el.properties?.name || el.type; // Use name if available for better mapping
                    counts[key] = (counts[key] || 0) + 1;
                }
            });

            // Map Pipe Lengths to Invoice Items
            Object.entries(pipeLengths).forEach(([name, totalLenMm]) => {
                // Convert mm to meters for invoice quantity
                const quantityMeters = totalLenMm / 1000.0;

                let price = 800; // Default
                let unit = 'm'; // Pipe is always meter in this calc

                // Clean name for matching (remove 'pipe' key if it was raw type)
                const searchName = name === 'pipe' ? 'パイプ' : name;

                const dbMat = materials?.find(m => m.name.includes(searchName) || (name === 'pipe' && m.category === 'HIVP'));

                if (dbMat) {
                    price = dbMat.unit_price;
                    // Even if master says '本', we calculated length in meters.
                    // Ideally strict check: if dbMat.unit is '本', we should convert length to pieces (e.g. / 4m)
                    // But for now, user requested "Length" reflection. So unit 'm' is correct for the Quantity we derived.
                    // We can stick to 'm' for pipes derived from drawing length.
                }

                materialItems.push({
                    item_name: name === 'pipe' ? 'HIVP 20mm 直管' : name,
                    quantity: parseFloat(quantityMeters.toFixed(1)), // 1 decimal place
                    unit: 'm', // Force meter
                    unit_price: price, // Price per meter assumed
                    amount: Math.round(quantityMeters * price),
                    source_type: 'material'
                });
            });

            // Map Fittings to Invoice Items
            Object.entries(counts).forEach(([name, count]) => {
                let DisplayName = name;
                let price = 150; // default fitting price
                let unit = '個';

                if (name === 'elbow') { DisplayName = 'HIVP 20mm エルボ'; price = 120; }
                if (name === 'tee') { DisplayName = 'HIVP 20mm チーズ'; price = 150; }
                if (name === 'socket') { DisplayName = 'HIVP 20mm ソケット'; price = 100; }
                if (name === 'cap') { DisplayName = 'HIVP 20mm キャップ'; price = 80; }

                // Override with DB
                const dbMat = materials?.find(m => m.name === name || m.name.includes(name));
                if (dbMat) {
                    DisplayName = dbMat.name;
                    price = dbMat.unit_price;
                    if (dbMat.unit) unit = dbMat.unit;
                }

                materialItems.push({
                    item_name: DisplayName,
                    quantity: count,
                    unit_price: price,
                    unit, // Reflected from DB
                    amount: count * price,
                    source_type: 'material'
                });
            });
        }

        // 4. Create Invoice Record
        const grandTotal = laborTotal + extraTotal + materialItems.reduce((acc, item) => acc + item.amount, 0);

        const { data: newInvoice, error: createError } = await supabase
            .from('invoices')
            .insert({
                project_id: projectId,
                issue_date: new Date().toISOString().split('T')[0],
                status: 'draft',
                total_amount: grandTotal
            })
            .select()
            .single();

        if (createError) throw createError;

        // 5. Create Invoice Items
        const invoiceItems = [
            // Labor
            {
                invoice_id: newInvoice.id,
                item_name: '工事費 (人工)',
                quantity: totalLaborHours,
                unit: '人日',
                unit_price: 3000, // Average or representative unit cost
                amount: laborTotal,
                source_type: 'labor'
            },
            // Extra
            {
                invoice_id: newInvoice.id,
                item_name: '諸経費・立替金',
                quantity: 1,
                unit: '式',
                unit_price: extraTotal,
                amount: extraTotal,
                source_type: 'expense'
            },
            // Materials
            ...materialItems.map(m => ({
                ...m,
                invoice_id: newInvoice.id
            }))
        ].filter(item => item.amount > 0); // Remove zero items

        if (invoiceItems.length > 0) {
            const { error: itemsInsertError } = await supabase
                .from('invoice_items')
                .insert(invoiceItems);

            if (itemsInsertError) throw itemsInsertError;
        }

        return NextResponse.json({ success: true, invoiceId: newInvoice.id });

    } catch (error: any) {
        console.error('Auto-Invoice Error:', error);
        return NextResponse.json({ error: error.message }, { status: 500 });
    }
}
