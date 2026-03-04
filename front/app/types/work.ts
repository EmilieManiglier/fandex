export type Work = {
  slug: string;
  title: string;
  poster: string | null;
  banner: string | null;
  release_date: string | null;
};

export type PaginatedWorks = {
  works: Work[];
  meta: {
    count: number;
    page: number;
  };
};
