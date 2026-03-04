export type Work = {
  banner: string;
  global_rating: number;
  original_language: string;
  poster: string;
  release_date: string;
  slug: string;
  title: string;
};

export type PaginatedWorks = {
  works: Work[];
  meta: {
    count: number;
    page: number;
  };
};
