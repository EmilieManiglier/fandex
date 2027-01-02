import type { PublicUser } from './user';
import type { Franchise } from './franchise';
import type { TO_WATCH_SLUG, WATCHED_SLUG } from './list';

export type Genre = {
  id?: number;
  name: string;
  slug: string;
};

// Actor (or voice actor) of a work, imported from TMDB
export type CastMember = {
  id?: number | null;
  name: string;
  // Name in its original script, e.g. "内山夕実" for "Yumi Uchiyama"
  original_name?: string | null;
  // Slug of their page, null for a name without latin letters (the page is then reached by id)
  slug?: string | null;
  character: string | null;
  photo: string | null;
};

// Actor and the works of the catalogue they played in, latest first, by page
export type Person = {
  id: number;
  slug: string | null;
  name: string;
  photo: string | null;
  works: (Work & { character: string | null })[];
  // Pagination of the works, count of the works the user does not hide
  meta: { count: number; page: number; limit: number };
};

export type CrewJob = 'director' | 'creator' | 'author' | 'artist';

export type CrewMember = {
  // TMDB person id, none for the AniList authors, who have an AniList staff id instead
  id?: number | null;
  anilist_id?: number | null;
  name: string;
  original_name?: string | null;
  job: CrewJob;
};

export const crewJobLabels: Record<CrewJob, string> = {
  director: 'Réalisation',
  creator: 'Création',
  author: 'Auteur',
  artist: 'Dessin'
} as const;

export type Work = {
  id: number;
  alternative_titles?: string[];
  banner: string | null;
  runtime?: number | null;
  cast_members?: CastMember[];
  crew_members?: CrewMember[];
  keywords?: string[];
  chapter_count: number | null;
  episode_count: number | null;
  // Date (YYYY-MM-DD) on which an admin last checked the number of episodes or chapters
  unit_count_updated_on?: string | null;
  franchise: Franchise | null;
  genres: Genre[];
  global_rating: number | null;
  original_language: string | null;
  poster: string | null;
  release_year: number | null;
  release_date: string | null;
  parent_work: Work | null;
  parent_work_id?: number | null;
  season_number: number | null;
  seasons: Work[];
  slug: string;
  status: 'finished' | 'ongoing' | 'cancelled' | 'upcoming';
  synopsis: string | null;
  title: string;
  work_type: WorkType;
  user_rating?: number | null;
  user_progress?: WorkProgress | null;
  // Seasons of a main work the user can still mark as watched at once, null without user or seasons
  user_seasons_left_count?: number | null;
  user_watch_date?: WorkWatchDate | null;
  // Not released yet: a release alert can be asked (work page only)
  upcoming_release?: boolean;
  // Whether the user asked to be told of the release by email, null when signed out
  user_release_alert?: boolean | null;
  // Default list holding the main work ("À voir" or "Vu"): the one of the main work on a season page
  user_main_list_status?: typeof WATCHED_SLUG | typeof TO_WATCH_SLUG | null;
  // Default list holding the work for the user, null when in none of them
  user_list_status?: typeof WATCHED_SLUG | typeof TO_WATCH_SLUG | null;
  user_watch_count?: number | null;
  // Works list only, for the signed in user: next season to follow of a main work they started
  next_season?: NextSeason | null;
  // Works list only, for the signed in user: the work (or the main work of a season) is in their "À voir" / "Vu" list
  to_watch?: boolean | null;
  watched?: boolean | null;
};

export type NextSeason = {
  season_number: number;
  slug: string;
  status: 'to_watch' | 'watching';
};

export type ProgressUnit = 'episode' | 'chapter';

// Current user progression in a work
export type WorkProgress = {
  current_unit: number;
  total: number | null;
  unit: ProgressUnit;
  percentage: number | null;
  // Only on a main work with seasons, whose progression sums the progressions of its seasons
  completed_seasons?: number;
  seasons_count?: number;
};

// Date on which the current user watched or read a work, only the year is always known
export type WorkWatchDate = {
  year: number;
  month: number | null;
  day: number | null;
};

// Movies have no progression
export const progressUnitByWorkType: Record<WorkType, ProgressUnit | null> = {
  movie: null,
  serie: 'episode',
  anime: 'episode',
  manga: 'chapter',
  manhwa: 'chapter'
} as const;

export const progressUnitLabels: Record<ProgressUnit, { singular: string; plural: string }> = {
  episode: { singular: 'Épisode', plural: 'épisodes' },
  chapter: { singular: 'Chapitre', plural: 'chapitres' }
} as const;

export type CommentVisibility = 'private' | 'public';

export type WorkComment = {
  author: PublicUser;
  readonly id: number;
  content: string;
  visibility: CommentVisibility;
  spoiler: boolean;
  // Hidden from the community by the moderation: it can no longer be published
  moderated: boolean;
  // Written by the signed in user
  own: boolean;
  created_at: string;
  updated_at: string;
};

export type PaginatedComments = {
  comments: WorkComment[];
  // next is missing on the last page
  meta: { count: number; page: number; limit: number; next?: number };
};

export const COMMENT_REPORT_REASONS = [
  'spoiler',
  'offensive',
  'harassment',
  'spam',
  'other'
] as const;

export type CommentReportReason = (typeof COMMENT_REPORT_REASONS)[number];

export const commentReportReasonLabels: Record<CommentReportReason, string> = {
  spoiler: 'Spoiler non signalé',
  offensive: 'Propos injurieux ou haineux',
  harassment: 'Harcèlement',
  spam: 'Spam ou publicité',
  other: 'Autre motif'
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

// Lightweight work returned by GET /works/suggestions (header search bar)
export type WorkSuggestion = Pick<
  Work,
  | 'id'
  | 'alternative_titles'
  | 'poster'
  | 'release_date'
  | 'release_year'
  | 'slug'
  | 'title'
  | 'work_type'
  | 'watched'
  | 'to_watch'
> & {
  // Cast or crew member whose name matched the search, null for a match on the titles or synopsis
  matched_person?: { name: string; role: 'cast' | 'crew' } | null;
};

export type WorkSuggestions = {
  works: WorkSuggestion[];
  meta: { count: number };
};

export type WorkStats = {
  total: number;
  by_type: Record<WorkType, number>;
};

// Time the current user spent on works, returned by GET /watch_stats. Times are in minutes, estimates included:
// estimated_minutes is the part estimated from the standard runtime of the work type (default_runtimes),
// rewatch_minutes the part spent on the viewings after the first one (watch count of the "Vu" list)
export type WatchTypeStats = {
  minutes: number;
  estimated_minutes: number;
  rewatch_minutes: number;
  // Movies, episodes or chapters counted
  units_count: number;
  works_count: number;
  // Works in the "Vu" list with an unknown number of episodes or chapters and no progression, left out of the time
  uncounted_works: UncountedWork[];
  // The most watched first
  languages: (WatchGroupStats & { language: string | null })[];
  // The most watched first: a work counts in each of its genres
  genres: (WatchGroupStats & Pick<Genre, 'slug' | 'name'>)[];
};

export type WatchGroupStats = {
  minutes: number;
  estimated_minutes: number;
  rewatch_minutes: number;
  works_count: number;
};

export type UncountedWork = Pick<Work, 'id' | 'title' | 'slug' | 'poster'>;

export type WatchStats = {
  total_minutes: number;
  estimated_minutes: number;
  rewatch_minutes: number;
  by_type: Record<WorkType, WatchTypeStats>;
  default_runtimes: Record<WorkType, number>;
};

export type WorkType = 'movie' | 'serie' | 'anime' | 'manga' | 'manhwa';

export const workTypes = {
  MOVIE: 'movie',
  SERIE: 'serie',
  ANIME: 'anime',
  MANGA: 'manga',
  MANHWA: 'manhwa'
} as const satisfies Record<string, WorkType>;

export const isWorkType = (value: unknown): value is WorkType =>
  Object.values(workTypes).includes(value as WorkType);

export const workTypeLabels: Record<WorkType, string> = {
  movie: 'Film',
  serie: 'Série',
  anime: 'Animé',
  manga: 'Manga',
  manhwa: 'Manhwa'
} as const;

export const workTypeLabelPlurals: Record<WorkType, string> = {
  movie: 'Films',
  serie: 'Séries',
  anime: 'Animés',
  manga: 'Mangas',
  manhwa: 'Manhwas'
} as const;

// Work found on an external API (TMDB, AniList) by GET /external_works, used to prefill the admin form
export type ExternalWork = {
  title: string;
  alternative_titles: string[];
  synopsis: string | null;
  poster: string | null;
  banner: string | null;
  work_type: WorkType;
  status: Work['status'];
  release_date: string | null;
  release_year?: number | null;
  original_language: string | null;
  chapter_count?: number | null;
  tmdb_id?: number | null;
  tmdb_rating?: number | null;
  anilist_id?: number | null;
  anilist_rating?: number | null;
  source: 'tmdb' | 'anilist';
  genre_ids: number[];
  custom_genres: string[];
  existing_work_slug: string | null;
  // Deleted by an admin who chose that the imports do not bring it back
  excluded: boolean;
};

export const externalSourceLabels: Record<ExternalWork['source'], string> = {
  tmdb: 'TMDB',
  anilist: 'AniList'
} as const;

export const externalSourceByWorkType: Record<WorkType, ExternalWork['source']> = {
  movie: 'tmdb',
  serie: 'tmdb',
  anime: 'tmdb',
  manga: 'anilist',
  manhwa: 'anilist'
} as const;
