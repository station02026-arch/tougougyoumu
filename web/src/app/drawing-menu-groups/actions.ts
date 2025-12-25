'use server';

import { createClient } from "@/lib/supabase/server";
import { revalidatePath } from "next/cache";
import { redirect } from "next/navigation";

export type DrawingMenuGroup = {
    id: number;
    name: string;
    category: string;
    icon_key: string | null;
    sort_order: number;
    row_index: number; // Added
    created_at: string;
};

export async function getMenuGroups() {
    const supabase = await createClient();

    const { data, error } = await supabase
        .from('drawing_menu_groups')
        .select('id, name, category, icon_key, sort_order, row_index')
        .order('sort_order', { ascending: true })
        .order('id', { ascending: true });

    if (error) {
        console.error('Error fetching menu groups:', error);
        return [];
    }

    return data as DrawingMenuGroup[];
}

export async function getMenuGroup(id: number) {
    const supabase = await createClient();
    const { data, error } = await supabase
        .from('drawing_menu_groups')
        .select('*')
        .eq('id', id)
        .single();

    if (error) {
        return null;
    }
    return data as DrawingMenuGroup;
}

export async function createMenuGroup(formData: FormData) {
    const supabase = await createClient();

    const name = formData.get('name') as string;
    const category = formData.get('category') as string;
    const icon_key = formData.get('icon_key') as string | null;
    const sort_order = parseInt(formData.get('sort_order') as string || '0');
    const row_index = parseInt(formData.get('row_index') as string || '1');

    const { error } = await supabase.from('drawing_menu_groups').insert({
        name,
        category,
        icon_key: icon_key || null,
        sort_order,
        row_index,
    });

    if (error) {
        throw new Error(error.message);
    }

    revalidatePath('/drawing-menu-groups');
    redirect('/drawing-menu-groups');
}

export async function updateMenuGroup(id: number, formData: FormData) {
    const supabase = await createClient();

    const name = formData.get('name') as string;
    const category = formData.get('category') as string;
    const icon_key = formData.get('icon_key') as string | null;
    const sort_order = parseInt(formData.get('sort_order') as string || '0');
    const row_index = parseInt(formData.get('row_index') as string || '1');

    const { error } = await supabase.from('drawing_menu_groups').update({
        name,
        category,
        icon_key: icon_key || null,
        sort_order,
        row_index,
    }).eq('id', id);

    if (error) {
        throw new Error(error.message);
    }

    revalidatePath('/drawing-menu-groups');
    redirect('/drawing-menu-groups');
}

export async function deleteMenuGroup(id: number) {
    const supabase = await createClient();

    // Check usage
    const { count, error: checkError } = await supabase
        .from('drawing_families')
        .select('*', { count: 'exact', head: true })
        .eq('menu_group_id', id);

    if (checkError) {
        return { success: false, error: checkError.message };
    }

    if (count && count > 0) {
        return { success: false, error: 'このグループは使用されているため削除できません (Linked Families exist).' };
    }

    const { error } = await supabase.from('drawing_menu_groups').delete().eq('id', id);

    if (error) {
        throw new Error(error.message);
    }

    revalidatePath('/drawing-menu-groups');
    return { success: true };
}
