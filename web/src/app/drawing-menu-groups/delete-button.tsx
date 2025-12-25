'use client';

import { useState, useTransition } from "react";
import { Trash2 } from "lucide-react";
import { Button } from "@/components/ui/button";
import { deleteMenuGroup } from "./actions";
import { toast } from "sonner";

export function DeleteMenuGroupButton({ id }: { id: number }) {
    const [isPending, startTransition] = useTransition();

    const handleDelete = async () => {
        if (!confirm('このグループを削除しますか？')) return;

        startTransition(async () => {
            try {
                const result = await deleteMenuGroup(id);
                if (result.success) {
                    toast.success('削除しました');
                } else {
                    toast.error(result.error || '削除に失敗しました');
                }
            } catch (e: any) {
                toast.error(e.message || 'エラーが発生しました');
            }
        });
    };

    return (
        <Button
            variant="ghost"
            size="icon"
            className="text-destructive"
            onClick={handleDelete}
            disabled={isPending}
        >
            <Trash2 className="w-4 h-4" />
        </Button>
    );
}
