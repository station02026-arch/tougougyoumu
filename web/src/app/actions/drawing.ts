'use server';

import { createClient } from "@/lib/supabase/server";

type DrawingElement = {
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
    materialMasterId?: number; // Ensure matching type with DB if possible, usually number or string
};

export async function updateDrawing(projectId: string, elements: DrawingElement[]) {
    const supabase = await createClient();

    // We need to find the drawing record for this project.
    // Assuming 'drawings' table has a 'project_id' column.

    // First check if it exists
    const { data: existing } = await supabase
        .from('drawings')
        .select('id')
        .eq('project_id', projectId)
        .maybeSingle();

    if (existing) {
        const { error } = await supabase
            .from('drawings')
            .update({ drawing_data: elements })
            .eq('id', existing.id);

        if (error) {
            console.error('Error updating drawing:', error);
            throw new Error('Failed to update drawing');
        }
    } else {
        // Create new if strictly needed, though typically it should exist via mobile app creation
        const { error } = await supabase
            .from('drawings')
            .insert({ project_id: projectId, drawing_data: elements });

        if (error) {
            console.error('Error creating drawing:', error);
            throw new Error('Failed to create drawing');
        }
    }
}
