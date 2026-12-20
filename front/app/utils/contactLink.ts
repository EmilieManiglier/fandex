import { ROUTES } from '~/constants/routeNames';

// Contact form prefilled to ask for the addition of a work missing from the catalogue
export const mediaRequestLink = (title = '') => ({
  path: ROUTES.contact,
  query: { subject: 'media_request', title: title.trim() || undefined }
});
