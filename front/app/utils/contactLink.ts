import { ROUTES } from '~/constants/routeNames';
import type { WorkType } from '~/types/work';

// Contact form prefilled to ask for the addition of a work missing from the catalogue
export const mediaRequestLink = (title = '') => ({
  path: ROUTES.contact,
  query: { subject: 'media_request', title: title.trim() || undefined }
});

// Admin work form with its external search prefilled with a work missing from the catalogue
export const newWorkLink = (search = '', workType: WorkType | null = null) => ({
  path: ROUTES.adminWorksNew,
  query: { search: search.trim() || undefined, work_type: workType ?? undefined }
});
