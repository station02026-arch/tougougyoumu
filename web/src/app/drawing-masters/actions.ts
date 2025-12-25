'use server';

import { createClient } from "@/lib/supabase/server";
import { revalidatePath } from "next/cache";

export async function deleteDrawingFamily(id: number) {
    const supabase = await createClient();

    // 1. Check usage in Product Models
    const { count, error: checkError } = await supabase
        .from('product_models')
        .select('*', { count: 'exact', head: true })
        .eq('drawing_family_id', id);

    if (checkError) {
        return { success: false, error: checkError.message };
    }

    if (count && count > 0) {
        return {
            success: false,
            error: 'この作図ファミリーは製品モデルで使用されているため削除できません。関連する製品モデルの紐付けを解除してから再度実行してください。'
        };
    }

    // 2. Delete Children (Masters) - cascading should ideally be handled by DB, but explicit here for safety or if cascade not set
    // Check if any specific master usage exists (if logic still relies on specific master IDs elsewhere?)
    // Assuming application logic now shifts to Family ID, keeping children deletion safe if Family is unused.

    const { error: deleteChildrenError } = await supabase
        .from('drawing_masters')
        .delete()
        .eq('drawing_family_id', id);

    if (deleteChildrenError) {
        return { success: false, error: `バリエーション削除エラー: ${deleteChildrenError.message}` };
    }

    // 3. Delete Family
    const { error } = await supabase.from('drawing_families').delete().eq('id', id);

    if (error) {
        return { success: false, error: error.message };
    }

    revalidatePath('/drawing-masters');
    return { success: true };
}

export async function updateDrawingFamily(id: number, data: {
    name: string;
    category: string;
    shape_type: string;
    menu_group_id: number | null;
    display_name: string;
    shape_data: any;
    connection_rules: any;
}) {
    const supabase = await createClient();

    // 1. Update Family
    const { error: familyUpdateError } = await supabase
        .from('drawing_families')
        .update({
            name: data.name,
            category: data.category,
            shape_type: data.shape_type,
            menu_group_id: data.menu_group_id,
        })
        .eq('id', id);

    if (familyUpdateError) {
        return { success: false, error: familyUpdateError.message };
    }

    // 2. Update Default Master (find by family_id and size is null)
    // First, find the default master
    const { data: masters } = await supabase
        .from('drawing_masters')
        .select('id')
        .eq('drawing_family_id', id)
        .is('size', null)
        .limit(1);

    const defaultMasterId = masters && masters.length > 0 ? masters[0].id : null;

    if (defaultMasterId) {
        const { error: masterUpdateError } = await supabase
            .from('drawing_masters')
            .update({
                name: data.name + " (Default)",
                category: data.category,
                shape_type: data.shape_type,
                display_name: data.display_name,
                shape_data: data.shape_data,
                connection_rules: data.connection_rules,
            })
            .eq('id', defaultMasterId);

        if (masterUpdateError) {
            return { success: false, error: "Default master update failed: " + masterUpdateError.message };
        }
    } else {
        // Create if missing
        const { error: createError } = await supabase
            .from('drawing_masters')
            .insert({
                drawing_family_id: id,
                size: null,
                name: data.name + " (Default)",
                category: data.category,
                shape_type: data.shape_type,
                display_name: data.display_name,
                shape_data: data.shape_data,
                connection_rules: data.connection_rules,
            });

        if (createError) {
            return { success: false, error: "Creating missing default master failed: " + createError.message };
        }
    }

    revalidatePath('/drawing-masters');
    return { success: true };
}
