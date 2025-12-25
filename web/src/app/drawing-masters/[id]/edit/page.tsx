import { Suspense } from 'react';
import { getMenuGroups } from '../../../drawing-menu-groups/actions';
import { EditDrawingMasterContent } from './client';

export default async function EditDrawingMasterPage() {
    const menuGroups = await getMenuGroups();

    return (
        <Suspense fallback={<div>Loading...</div>}>
            <EditDrawingMasterContent menuGroups={menuGroups} />
        </Suspense>
    );
}
