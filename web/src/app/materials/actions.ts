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
