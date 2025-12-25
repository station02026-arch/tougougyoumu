
import { Suspense } from 'react';
import { getMenuGroups } from '../../drawing-menu-groups/actions';
import { NewDrawingMasterContent } from './client';

export default async function NewDrawingMasterPage() {
    const menuGroups = await getMenuGroups();
    return (
        <Suspense fallback={<div>Loading...</div>}>
            <NewDrawingMasterContent menuGroups={menuGroups} />
        </Suspense>
    );
}
