export type Genre = {
  name: string;
  slug: string;
};

export type Work = {
  banner: string | null;
  genres: Genre[];
  global_rating: number | null;
  original_language: string | null;
  poster: string | null;
  release_date: string | null;
  slug: string;
  synopsis: string | null;
  title: string;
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

export type WorkType = 'movie' | 'serie' | 'anime' | 'manga';

export const workTypes: Record<string, WorkType> = {
  MOVIE: 'movie',
  SERIE: 'serie',
  ANIME: 'anime',
  MANGA: 'manga'
} as const;
