// Lets a detail page override its breadcrumb label once its data (e.g. list name) is loaded
export const useBreadcrumbLabel = () => useState<string | null>('breadcrumbLabel', () => null);
