import type { WorkType } from './work';

// How the user picks the value of a filter
export type FilterSelection = 'multiple' | 'single' | 'range' | 'toggle';

export type YearRange = { from: number | null; to: number | null };

export type FilterValue = string[] | string | YearRange | boolean | null;

export type FilterOption = { value: string; label: string };

// Option searched through the API, with the number of works it matches
export type RemoteFilterOption = FilterOption & { count: number };

// Counts returned by GET /works/facets: each facet ignores its own filter
export type WorkFacets = {
  total: number;
  work_types: Partial<Record<WorkType, number>>;
  genres: Record<string, number>;
  countries: Record<string, number>;
  status: Record<string, number>;
  min_rating: Record<string, number>;
  blocking_filter: { filter: string; count: number } | null;
};

export type CatalogueFilter = {
  // Identifies the filter in the URL state and in `blocking_filter` of the facets
  key: string;
  label: string;
  selection: FilterSelection;
  // Shown as a pill on desktop and as a shortcut on mobile, the others are in the "Tous les filtres" panel
  pinned: boolean;
  // URL and API params read by the filter: one param, or [from, to] for a range
  params: string[];
  // Work types the filter applies to, all of them when omitted
  workTypes?: WorkType[];
  requiresAuth?: boolean;
  // Not offered within a list (e.g. hiding the listed works)
  catalogueOnly?: boolean;
  // Static options, filters with dynamic options (e.g. genres) get them from useCatalogueFilterOptions
  options?: FilterOption[];
  // Adds a search field above the options when there are many of them
  searchable?: boolean;
  // API path searching the options as the user types, when they are too many to be all loaded (e.g. keywords)
  remoteOptions?: string;
  // Facet holding the number of works per option
  facet?: Exclude<keyof WorkFacets, 'total' | 'work_types' | 'blocking_filter'>;
  // Short sentence displayed under the label in the filters panel
  description?: string;
  // Formats an option in the active filter chips (defaults to the option label)
  chipLabel?: (optionLabel: string) => string;
};

export type FilterState = Record<string, FilterValue>;

export type SortOption = {
  value: string;
  label: string;
  // Params sent to the API, none means the API default order
  params: Record<string, string>;
  requiresAuth?: boolean;
  // Only offered when a search term is set
  requiresSearch?: boolean;
  // Only offered within a list
  listOnly?: boolean;
};
