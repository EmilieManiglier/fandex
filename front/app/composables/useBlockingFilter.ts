import type { Ref } from 'vue';
import type { WorkFacets } from '~/types/catalogue';
import { workTypeLabelPlurals } from '~/types/work';
import type { CatalogueScope } from '~/composables/useCatalogueScope';

// When nothing matches, the API tells which filter brings back the most works once removed
export const useBlockingFilter = (
  facets: Ref<WorkFacets | null | undefined>,
  scope: CatalogueScope = useCatalogueScope()
) => {
  const {
    search,
    selectedWorkTypes,
    availableFilters,
    filters,
    setFilter,
    clearWorkTypes,
    removeSearch
  } = useCatalogueFilters(scope);
  const typesFormatter = new Intl.ListFormat('fr', { type: 'conjunction' });
  const { optionLabel } = useCatalogueFilterOptions();

  return computed(() => {
    const blocking = facets.value?.blocking_filter;
    if (!blocking) return null;

    const count = `${formatExactCount(blocking.count)} œuvre${blocking.count > 1 ? 's' : ''}`;

    if (blocking.filter === 'search') {
      return { label: `Retirer la recherche « ${search.value} »`, count, remove: removeSearch };
    }
    if (blocking.filter === 'work_type' && selectedWorkTypes.value.length) {
      const types = typesFormatter.format(
        selectedWorkTypes.value.map((type) => workTypeLabelPlurals[type].toLowerCase())
      );
      return {
        label: `Voir tous les types, pas seulement les ${types}`,
        count,
        remove: clearWorkTypes
      };
    }

    const filter = availableFilters.value.find((item) => item.key === blocking.filter);
    if (!filter) return null;

    const summary = summarizeFilterValue(filter, filters.value[filter.key]!, (value) =>
      optionLabel(filter, value)
    );
    return {
      label: `Retirer le filtre ${filter.label}${summary ? ` (${summary})` : ''}`,
      count,
      remove: () => setFilter(filter.key, emptyFilterValue(filter))
    };
  });
};
