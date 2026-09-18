import type { Work } from '~/types/work';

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
