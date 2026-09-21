import type { Season } from '~/types/season';
import type { User } from './user';

export type Genre = {
  id?: number;
  name: string;
  slug: string;
};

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
  name: string;
  slug: string;
  works: FranchiseWork[];
};

export type Work = {
  alternative_titles?: string[];
  banner: string | null;
  franchise: Franchise | null;
  genres: Genre[];
  global_rating: number | null;
  original_language: string | null;
  poster: string | null;
  release_date: string | null;
  seasons: Season[];
  slug: string;
  status: 'finished' | 'ongoing' | 'cancelled';
  synopsis: string | null;
  title: string;
  work_type: WorkType;
  user_rating?: number | null;
};

export type WorkComment = {
  author: User;
  readonly id: number;
  content: string;
  visibility: 'private' | 'public';
  created_at: string;
  updated_at: string;
};

export type PaginatedWorks = {
  works: Work[];
  meta: {
    count: number;
    page: number;
    limit: number;
    next: number | null;
  };
};

export type WorkStats = {
  total: number;
  by_type: Record<WorkType, number>;
};

export type WorkType = 'movie' | 'serie' | 'anime' | 'manga';

export const workTypes = {
  MOVIE: 'movie',
  SERIE: 'serie',
  ANIME: 'anime',
  MANGA: 'manga'
} as const satisfies Record<string, WorkType>;

export const workTypeLabels: Record<WorkType, string> = {
  movie: 'Film',
  serie: 'Série',
  anime: 'Animé',
  manga: 'Manga'
} as const;

export const workTypeLabelPlurals: Record<WorkType, string> = {
  movie: 'Films',
  serie: 'Séries',
  anime: 'Animés',
  manga: 'Mangas'
} as const;
