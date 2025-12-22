'use server';

import { createClient } from "@/lib/supabase/server";
import { revalidatePath } from "next/cache";

export async function deleteDrawingMaster(id: number) {
    const supabase = await createClient();

    // Attempt delete
    const { error } = await supabase.from('drawing_masters').delete().eq('id', id);

    if (error) {
        // Check for FK violation
        if (error.code === '23503') {
            return {
                success: false,
                error: 'この作図マスタは使用されているため削除できません。関連する材料マスタの紐付けを解除してから再度実行してください。',
                code: error.code
            };
        }
        return { success: false, error: error.message, code: error.code };
    }

    revalidatePath('/drawing-masters');
    return { success: true };
}
