import type { Genre, WorkType } from './work';

export type FranchiseWork = {
  banner: string | null;
  genres: Genre[];
  global_rating: number | null;
  original_language: string | null;
  poster: string | null;
  release_date: string | null;
  slug: string;
  status: 'finished' | 'ongoing' | 'cancelled';
  synopsis: string | null;
  title: string;
  work_type: WorkType;
};

export type Franchise = {
  id: number;
  banner?: string | null;
  description?: string | null;
  name: string;
  poster?: string | null;
  slug: string;
  works?: FranchiseWork[];
};

export type PaginatedFranchises = {
  franchises: Franchise[];
  meta: {
    count: number;
    page: number;
    limit: number;
    next: number | null;
  };
};
