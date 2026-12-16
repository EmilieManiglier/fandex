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
    key: 'status',
    label: 'Statut',
    selection: 'single',
    pinned: true,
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
    options: [
      { value: '9', label: '9 et plus' },
      { value: '8', label: '8 et plus' },
      { value: '7', label: '7 et plus' },
      { value: '6', label: '6 et plus' }
    ],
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
    description: 'Cacher les œuvres déjà présentes dans vos listes'
  }
];

export const DEFAULT_SORT = 'latest';
export const RELEVANCE_SORT = 'relevance';

export const SORT_OPTIONS: SortOption[] = [
  { value: RELEVANCE_SORT, label: 'Pertinence', params: {}, requiresSearch: true },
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
