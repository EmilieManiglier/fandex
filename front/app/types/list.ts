import type { Work, WorkType } from '~/types/work';

export const FAVORITES_SLUG = 'favorites';
export const TO_WATCH_SLUG = 'to-watch';
export const WATCHED_SLUG = 'watched';

// A work can only be in one of these lists at a time
export const EXCLUSIVE_LIST_SLUGS: Record<string, string> = {
  [TO_WATCH_SLUG]: WATCHED_SLUG,
  [WATCHED_SLUG]: TO_WATCH_SLUG
};

const READING_WORK_TYPES: WorkType[] = ['manga', 'manhwa'];
const watchingListNames: Record<string, string> = {
  [TO_WATCH_SLUG]: 'À voir',
  [WATCHED_SLUG]: 'Vu'
};
const readingListLabels: Record<string, string> = {
  [TO_WATCH_SLUG]: 'À lire',
  [WATCHED_SLUG]: 'Lu'
};

// Default lists are named after watching ("À voir", "Vu"): use reading labels for mangas and manhwas,
// unless the user renamed the list
export function defaultListLabel(list: List, workType?: WorkType): string {
  const isReadingWork = !!workType && READING_WORK_TYPES.includes(workType);
  const hasDefaultName = list.is_auto_list && watchingListNames[list.slug] === list.name;
  return (hasDefaultName && isReadingWork && readingListLabels[list.slug]) || list.name;
}

export type List = {
  readonly created_at: string;
  name: string;
  description: string | null;
  slug: string;
  is_public: boolean;
  is_auto_list: boolean;
  works_count: number;
  works?: Work[];
  work_slugs?: string[];
};

export type PaginatedLists = {
  lists: List[];
};
