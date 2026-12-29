import type { CatalogueFilter, SortOption } from '~/types/catalogue';

/*
 * Filters of the catalogue. Each one is fully described here: adding an object makes it appear in the
 * desktop pills (when pinned), the "Tous les filtres" panel and the mobile sheet, its chips and the URL.
 * The API must accept its params (see WorksQuery::FILTER_PARAMS), and return its facet for the counts.
 *
 * Example, once the platforms are synchronized:
 * { key: 'platforms', label: 'Plateforme', selection: 'multiple', pinned: false, params: ['platforms'],
 *   workTypes: ['movie', 'serie', 'anime'], facet: 'platforms' }
 */
export const CATALOGUE_FILTERS: CatalogueFilter[] = [
  {
    key: 'genres',
    label: 'Genres',
    selection: 'multiple',
    pinned: true,
    params: ['genres'],
    searchable: true,
    facet: 'genres'
  },
  {
    key: 'keywords',
    label: 'Mots-clés',
    selection: 'multiple',
    pinned: false,
    params: ['keywords'],
    remoteOptions: '/works/keywords',
    description: 'Thèmes des œuvres, en anglais (ex. music, time travel)'
  },
  {
    key: 'status',
    label: 'Statut',
    selection: 'single',
    pinned: false,
    params: ['status'],
    facet: 'status',
    options: [
      { value: 'ongoing', label: 'En cours' },
      { value: 'finished', label: 'Terminé' },
      { value: 'upcoming', label: 'À venir' },
      { value: 'cancelled', label: 'Annulé' }
    ]
  },
  {
    key: 'min_rating',
    label: 'Note',
    selection: 'single',
    pinned: false,
    params: ['min_rating'],
    facet: 'min_rating',
    description: 'Note globale minimale, sur 10',
    // From 10 down to 1: a minimal rating of 10 only matches the works rated 10
    options: Array.from({ length: 10 }, (_, index) => 10 - index).map((rating) => ({
      value: String(rating),
      label: rating === 10 ? '10' : `${rating} et plus`
    })),
    chipLabel: (optionLabel) => `Note ${optionLabel}`
  },
  {
    key: 'countries',
    label: "Langue d'origine",
    selection: 'multiple',
    pinned: false,
    params: ['countries'],
    searchable: true,
    facet: 'countries'
  },
  {
    key: 'release_year',
    label: 'Année de sortie',
    selection: 'range',
    pinned: false,
    params: ['year_from', 'year_to']
  },
  {
    key: 'hide_listed',
    label: 'Masquer mes listes',
    selection: 'toggle',
    pinned: false,
    params: ['hide_listed'],
    requiresAuth: true,
    catalogueOnly: true,
    description: 'Cacher les œuvres déjà présentes dans vos listes'
  }
];

export const DEFAULT_SORT = 'latest';
export const RELEVANCE_SORT = 'relevance';
export const LIST_DEFAULT_SORT = 'last_added';

export const SORT_OPTIONS: SortOption[] = [
  { value: RELEVANCE_SORT, label: 'Pertinence', params: {}, requiresSearch: true },
  {
    value: LIST_DEFAULT_SORT,
    label: 'Derniers ajouts',
    params: { sort_by: 'added_at', sort_order: 'desc' },
    listOnly: true
  },
  {
    value: 'first_added',
    label: 'Premiers ajouts',
    params: { sort_by: 'added_at', sort_order: 'asc' },
    listOnly: true
  },
  {
    value: DEFAULT_SORT,
    label: 'Plus récentes',
    params: { sort_by: 'release_date', sort_order: 'desc' }
  },
  {
    value: 'oldest',
    label: 'Plus anciennes',
    params: { sort_by: 'release_date', sort_order: 'asc' }
  },
  {
    value: 'recently_updated',
    label: 'Récemment mis à jour',
    params: { sort_by: 'updated_at', sort_order: 'desc' }
  },
  {
    value: 'best_rated',
    label: 'Mieux notées',
    params: { sort_by: 'global_rating', sort_order: 'desc' }
  },
  {
    value: 'worst_rated',
    label: 'Moins bien notées',
    params: { sort_by: 'global_rating', sort_order: 'asc' }
  },
  { value: 'user_rating', label: 'Ma note', params: { user_rating: 'desc' }, requiresAuth: true },
  { value: 'title', label: 'Titre (A → Z)', params: { sort_by: 'title', sort_order: 'asc' } }
];
