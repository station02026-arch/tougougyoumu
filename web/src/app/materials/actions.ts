'use server';

import { createClient } from "@/lib/supabase/server";
import { revalidatePath } from "next/cache";
import { redirect } from "next/navigation";

export async function deleteMaterial(id: number) {
    const supabase = await createClient();

    // Check for dependent records if necessary, or let DB constraints handle it
    const { error } = await supabase.from('materials').delete().eq('id', id);

    if (error) {
        console.error('Delete Error:', error);
        return { success: false, error: error.message, code: error.code };
    }

    revalidatePath('/materials');
    return { success: true };
}

export async function deleteProductModel(id: string) {
    const supabase = await createClient();

    // Cascading delete relies on DB constraints typically, 
    // but usually product_models -> materials is ON DELETE CASCADE or RESTRICT
    // If restrict, we must delete materials first. 
    // Assuming standard behavior or CASCADE, we try to delete parent.
    // If it fails due to FK, we'll know.
    // However, materials table usually has FK to product_models.

    // Safest: Delete materials first? Or trust Postgres CASCADE?
    // Let's rely on manual deletion of children if needed, or cascading if configured.
    // But explicit deletion is safer in code if unsure of Schema.
    // Materials table: product_model_id references product_models.

    // Delete variants first to be safe
    const { error: variantError } = await supabase
        .from('materials')
        .delete()
        .eq('product_model_id', id);

    if (variantError) {
        return { success: false, error: "Variants delete failed: " + variantError.message };
    }

    const { error } = await supabase.from('product_models').delete().eq('id', id);

    if (error) {
        return { success: false, error: error.message };
    }

    revalidatePath('/materials');
    return { success: true };
}


// Helper type for safe ID handling (Supabase uses both Int and UUID depending on table history)
type ID = string | number;

interface Variant {
    id?: number; // Materials table might still be using Int/Serial?
    size: string;
    unit_price: number;
    drawing_master_id?: number | null; // Individual drawing override
    isDeleted?: boolean;
}

interface ProductModelInput {
    category: string;
    name: string;
    drawing_family_id?: ID | null;
    variants: Variant[];
}

export async function createProductModel(input: ProductModelInput) {
    const supabase = await createClient();

    // 1. Create Model
    const { data: model, error: modelError } = await supabase
        .from('product_models')
        .insert({
            category: input.category,
            name: input.name,
            drawing_family_id: input.drawing_family_id,
        })
        .select()
        .single();

    if (modelError) {
        console.error('Create Model Error:', modelError);
        return { success: false, error: modelError.message };
    }

    // 2. Create Variants
    const variantsToInsert = input.variants
        .filter(v => v.size)
        .map(v => ({
            product_model_id: model.id,
            category: input.category,
            name: input.name,
            size: v.size,
            unit_price: v.unit_price,
            drawing_master_id: v.drawing_master_id || null,
        }));

    if (variantsToInsert.length > 0) {
        const { error: variantError } = await supabase
            .from('materials')
            .insert(variantsToInsert);

        if (variantError) {
            console.error('Create Variants Error:', variantError);
            // Note: Model created but variants failed. 
            // In a real transaction we'd rollback, but Supabase HTTP API doesn't support convenient transactions.
            // We'll return error but model exists.
            return { success: false, error: "Model created but variants failed: " + variantError.message };
        }
    }

    revalidatePath('/materials');
    return { success: true, id: model.id };
}

export async function updateProductModel(id: ID, input: ProductModelInput) {
    const supabase = await createClient();

    // 1. Update Model
    const { error: modelError } = await supabase
        .from('product_models')
        .update({
            category: input.category,
            name: input.name,
            drawing_family_id: input.drawing_family_id,
            updated_at: new Date().toISOString(),
        })
        .eq('id', id);

    if (modelError) {
        return { success: false, error: modelError.message };
    }

    // 2. Process Variants
    const activeVariants = input.variants.filter(v => !v.isDeleted && v.size);

    // 2a. Update Existing Variants (Logic: Upsert is fine if ID is provided, but Update is clearer)
    const variantsToUpdate = activeVariants
        .filter(v => v.id)
        .map(v => ({
            id: v.id,
            product_model_id: id,
            category: input.category,
            name: input.name,
            size: v.size,
            unit_price: v.unit_price,
            drawing_master_id: v.drawing_master_id || null,
            // updated_at is likely typically handled by trigger or not present on materials row directly
        }));

    if (variantsToUpdate.length > 0) {
        const { error: upsertError } = await supabase
            .from('materials')
            .upsert(variantsToUpdate);

        if (upsertError) {
            console.error('Update Variants Error:', upsertError);
            return { success: false, error: upsertError.message };
        }
    }

    // 2b. Insert New Variants (Omit ID)
    const variantsToInsert = activeVariants
        .filter(v => !v.id)
        .map(v => ({
            product_model_id: id,
            category: input.category,
            name: input.name,
            size: v.size,
            unit_price: v.unit_price,
            drawing_master_id: v.drawing_master_id || null,
        }));

    if (variantsToInsert.length > 0) {
        const { error: insertError } = await supabase
            .from('materials')
            .insert(variantsToInsert);

        if (insertError) {
            console.error('Insert Variants Error:', insertError);
            return { success: false, error: insertError.message };
        }
    }

    // Delete
    const idsToDelete = input.variants
        .filter(v => v.isDeleted && v.id)
        .map(v => v.id);

    if (idsToDelete.length > 0) {
        const { error: deleteError } = await supabase
            .from('materials')
            .delete()
            .in('id', idsToDelete);

        if (deleteError) {
            console.error('Delete Variants Error:', deleteError);
            return { success: false, error: deleteError.message };
        }
    }

    revalidatePath('/materials');
    return { success: true };
}
