import type { Genre, WorkSuggestion, WorkType } from './work';

export type FranchiseWork = {
  banner: string | null;
  genres: Genre[];
  global_rating: number | null;
  original_language: string | null;
  poster: string | null;
  release_date: string | null;
  release_year: number | null;
  slug: string;
  status: 'finished' | 'ongoing' | 'cancelled' | 'upcoming';
  synopsis: string | null;
  title: string;
  to_watch?: boolean | null;
  watched?: boolean | null;
  user_rating?: number | null;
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
  works_count?: number;
  // Only in a work response: true when the franchise is the one of the main work of a season
  inherited?: boolean;
};

export type FranchiseExternalId = {
  source: 'tmdb' | 'anilist';
  external_id: number;
};

// Franchise returned by the franchises API (show, create, update and works management)
export type FranchiseDetails = Omit<Franchise, 'works'> & {
  external_ids: FranchiseExternalId[];
  works: WorkSuggestion[];
  works_count: number;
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
