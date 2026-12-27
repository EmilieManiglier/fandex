import type { Work, WorkType } from '~/types/work';

export const FAVORITES_SLUG = 'favorites';
export const TO_WATCH_SLUG = 'to-watch';
export const WATCHED_SLUG = 'watched';

const READING_WORK_TYPES: WorkType[] = ['manga', 'manhwa'];
const readingListLabels: Record<string, string> = {
  [TO_WATCH_SLUG]: 'À lire',
  [WATCHED_SLUG]: 'Lu'
};

const watchingListLabels: Record<string, string> = {
  [TO_WATCH_SLUG]: 'À voir',
  [WATCHED_SLUG]: 'Vu'
};

export function statusListLabel(
  slug: typeof TO_WATCH_SLUG | typeof WATCHED_SLUG,
  workType: WorkType
) {
  return (READING_WORK_TYPES.includes(workType) ? readingListLabels : watchingListLabels)[slug]!;
}

// Default lists are named after watching ("À voir", "Vu"): use reading labels for mangas and manhwas,
// unless the user renamed the list
export function defaultListLabel(list: List, workType?: WorkType): string {
  const isReadingWork = !!workType && READING_WORK_TYPES.includes(workType);
  return (list.has_default_name && isReadingWork && readingListLabels[list.slug]) || list.name;
}

export type List = {
  readonly created_at: string;
  name: string;
  description: string | null;
  slug: string;
  is_public: boolean;
  is_auto_list: boolean;
  // Slug of the default list a work is removed from when added to this one
  exclusive_list_slug: string | null;
  has_default_name: boolean;
  works_count: number;
  works?: Work[];
  work_slugs?: string[];
};

export type PaginatedLists = {
  lists: List[];
};
