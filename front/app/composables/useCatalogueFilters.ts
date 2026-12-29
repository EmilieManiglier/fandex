import type { LocationQueryRaw } from 'vue-router';
import {
  CATALOGUE_FILTERS,
  DEFAULT_SORT,
  LIST_DEFAULT_SORT,
  RELEVANCE_SORT,
  SORT_OPTIONS
} from '~/constants/catalogueFilters';
import type { CatalogueFilter, FilterState, FilterValue } from '~/types/catalogue';
import type { CatalogueScope } from '~/composables/useCatalogueScope';
import { workTypes, type WorkType } from '~/types/work';
import {
  filterParams,
  isFilterActive,
  readFilterValue,
  type FilterParams
} from '~/utils/catalogueFilters';

const VALID_WORK_TYPES: string[] = Object.values(workTypes);

// Filters of the catalogue: the URL is the source of truth, so that a filtered search can be shared.
// Within a list, the same filters apply to the works of the list (the scope is provided by the list page)
export const useCatalogueFilters = (scope: CatalogueScope = useCatalogueScope()) => {
  const route = useRoute();
  const router = useRouter();
  const { currentUser } = storeToRefs(useAuthStore());

  // Several types can be selected: the works of any of them are shown. None selected means every type
  const selectedWorkTypes = computed<WorkType[]>(() => {
    const value = route.query.work_type;
    const values = Array.isArray(value) ? value : [value];
    return VALID_WORK_TYPES.filter((type) => values.includes(type)) as WorkType[];
  });

  const search = computed(() => (typeof route.query.search === 'string' ? route.query.search : ''));

  function isFilterAvailable(filter: CatalogueFilter, types: WorkType[]): boolean {
    if (filter.requiresAuth && !currentUser.value) return false;
    if (filter.catalogueOnly && scope) return false;
    return (
      !types.length || !filter.workTypes || types.some((type) => filter.workTypes!.includes(type))
    );
  }

  const availableFilters = computed(() =>
    CATALOGUE_FILTERS.filter((filter) => isFilterAvailable(filter, selectedWorkTypes.value))
  );

  const sortOptions = computed(() =>
    SORT_OPTIONS.filter(
      (option) =>
        (!option.requiresAuth || !!currentUser.value) &&
        (!option.requiresSearch || !!search.value) &&
        (!option.listOnly || !!scope)
    )
  );

  const defaultSort = computed(() => {
    if (search.value) return RELEVANCE_SORT;
    return scope ? LIST_DEFAULT_SORT : DEFAULT_SORT;
  });

  const sort = computed(() => {
    const value = route.query.sort;
    return sortOptions.value.some((option) => option.value === value)
      ? (value as string)
      : defaultSort.value;
  });

  const filters = computed<FilterState>(() =>
    Object.fromEntries(
      availableFilters.value.map((filter) => [filter.key, readFilterValue(filter, route.query)])
    )
  );

  function countActive(state: FilterState): number {
    return availableFilters.value.filter((filter) => isFilterActive(filter, state[filter.key]!))
      .length;
  }

  const activeCount = computed(() => countActive(filters.value));

  function paramsOf(state: FilterState, filtersToWrite = availableFilters.value): FilterParams {
    return Object.assign(
      {},
      ...filtersToWrite.map((filter) => filterParams(filter, state[filter.key] ?? null))
    );
  }

  // Every change of the filters brings back to the first page, at the top of the list since Nuxt keeps the
  // scroll position when only the query changes
  async function updateQuery(patch: LocationQueryRaw) {
    await router.replace({ query: { ...route.query, ...patch, page: undefined } });
    window.scrollTo({ top: 0 });
  }

  function applyFilters(state: FilterState) {
    updateQuery(paramsOf(state));
  }

  function setFilter(key: string, value: FilterValue) {
    const filter = availableFilters.value.find((item) => item.key === key);
    if (filter) updateQuery(filterParams(filter, value));
  }

  function clearedParams(): FilterParams {
    return Object.fromEntries(
      CATALOGUE_FILTERS.flatMap((filter) => filter.params).map((param) => [param, undefined])
    );
  }

  function clearFilters() {
    updateQuery(clearedParams());
  }

  function clearAll() {
    updateQuery({ ...clearedParams(), search: undefined });
  }

  function setWorkTypes(types: WorkType[]) {
    // Filters that do not apply to the new types (e.g. a platform for mangas) are removed
    const droppedParams = CATALOGUE_FILTERS.filter((filter) => !isFilterAvailable(filter, types))
      .flatMap((filter) => filter.params)
      .map((param) => [param, undefined]);

    updateQuery({
      ...Object.fromEntries(droppedParams),
      work_type: types.length ? types : undefined
    });
  }

  function toggleWorkType(type: WorkType) {
    setWorkTypes(
      selectedWorkTypes.value.includes(type)
        ? selectedWorkTypes.value.filter((selected) => selected !== type)
        : [...selectedWorkTypes.value, type]
    );
  }

  function clearWorkTypes() {
    setWorkTypes([]);
  }

  function setSort(value: string) {
    updateQuery({ sort: value === defaultSort.value ? undefined : value });
  }

  function removeSearch() {
    updateQuery({
      search: undefined,
      sort: route.query.sort === RELEVANCE_SORT ? undefined : route.query.sort
    });
  }

  // Params sent to GET /works and GET /works/facets
  function apiQuery(state: FilterState = filters.value): Record<string, string | string[]> {
    const sortParams = SORT_OPTIONS.find((option) => option.value === sort.value)?.params ?? {};
    const params: FilterParams = {
      ...paramsOf(state),
      ...sortParams,
      work_type: selectedWorkTypes.value.length ? selectedWorkTypes.value : undefined,
      search: search.value || undefined,
      list: scope?.listSlug
    };

    return Object.fromEntries(
      Object.entries(params)
        .filter((entry): entry is [string, string | string[]] => !!entry[1])
        .map(([key, value]) => [Array.isArray(value) ? `${key}[]` : key, value])
    );
  }

  return {
    scope,
    selectedWorkTypes,
    search,
    sort,
    sortOptions,
    availableFilters,
    filters,
    activeCount,
    countActive,
    applyFilters,
    setFilter,
    clearFilters,
    clearAll,
    toggleWorkType,
    clearWorkTypes,
    setSort,
    removeSearch,
    apiQuery
  };
};
