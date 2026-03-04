export type Genre = {
  name: string;
  slug: string;
};

export type Work = {
  banner: string;
  genres: Genre[];
  global_rating: number;
  original_language: string;
  poster: string;
  release_date: string;
  slug: string;
  synopsis: string;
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
