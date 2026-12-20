import type { WorkFacets } from '~/types/catalogue';
import type { PaginatedWorks } from '~/types/work';
import type { CatalogueScope } from '~/composables/useCatalogueScope';

// Filtered works of the catalogue or of a list, their facets and the current page, all read from the URL.
// Every composable is called before awaiting, so that it keeps the component context: await `ready` in the page
// `limit` is the number of works per page, the API default when left out. `refreshOnListSave` reloads the works
// once one is added to a list from a card, for pages which do not reload their data themselves
export const useCatalogueWorks = (
  scope: CatalogueScope = useCatalogueScope(),
  { limit, refreshOnListSave = false }: { limit?: number; refreshOnListSave?: boolean } = {}
) => {
  const route = useRoute();
  const router = useRouter();
  const { apiQuery } = useCatalogueFilters(scope);

  const currentPage = computed({
    get: () => Number(route.query.page) || 1,
    set: async (value) => {
      await router.push({ query: { ...route.query, page: value > 1 ? value : undefined } });
      // Nuxt keeps the scroll position when only the query changes: go back to the top of the list
      window.scrollTo({ top: 0 });
    }
  });

  const worksFetch = useApiFetch<PaginatedWorks>('/works', {
    query: computed(() => ({ ...apiQuery(), page: currentPage.value, limit }))
  });
  const facetsFetch = useApiFetch<WorkFacets>('/works/facets', {
    query: computed(() => apiQuery())
  });
  const blockingFilter = useBlockingFilter(facetsFetch.data, scope);

  // Removing works (e.g. from a list) can leave the current page empty: go back to the last page with works
  // A work added to a list from a card leaves the results when the listed works are hidden, or may change its
  // "Vu" mention
  const { savedAt } = useAddToListModal();
  watch(savedAt, () => {
    if (apiQuery().hide_listed) refresh();
    else if (refreshOnListSave) worksFetch.refresh();
  });

  watch(worksFetch.data, (data) => {
    if (!data?.meta || data.works.length || currentPage.value === 1) return;

    const lastPage = Math.max(1, Math.ceil(data.meta.count / data.meta.limit));
    if (lastPage < currentPage.value) currentPage.value = lastPage;
  });

  async function refresh() {
    await Promise.all([worksFetch.refresh(), facetsFetch.refresh()]);
  }

  return {
    currentPage,
    worksData: worksFetch.data,
    facets: facetsFetch.data,
    blockingFilter,
    refresh,
    ready: Promise.all([worksFetch, facetsFetch])
  };
};
