import type { CatalogueFilter, FilterOption, WorkFacets } from '~/types/catalogue';
import type { Genre } from '~/types/work';

// Options of the catalogue filters: static ones from the configuration, dynamic ones loaded here
export const useCatalogueFilterOptions = () => {
  const config = useRuntimeConfig();

  const { data: genres } = useLazyFetch(`${config.public.apiBaseUrl}/api/v1/genres`, {
    key: 'work-genres',
    transform: (response: Genre[]) =>
      response.map((genre) => ({ label: genre.name, value: genre.slug }))
  });

  // Only the languages of the catalogue works are offered
  const { data: languages } = useLazyFetch(`${config.public.apiBaseUrl}/api/v1/works/languages`, {
    key: 'work-languages',
    transform: (codes: string[]) =>
      codes
        .map((code) => {
          const name = getLanguageName(code) || code.toUpperCase();
          return { value: code, label: name.charAt(0).toUpperCase() + name.slice(1) };
        })
        .sort((first, second) => first.label.localeCompare(second.label, 'fr'))
  });

  const dynamicOptions = computed<Record<string, FilterOption[]>>(() => ({
    genres: genres.value ?? [],
    countries: languages.value ?? []
  }));

  function optionsOf(filter: CatalogueFilter): FilterOption[] {
    return filter.options ?? dynamicOptions.value[filter.key] ?? [];
  }

  // Remote options are not loaded: their value (e.g. a lowercased keyword) is displayed with a leading capital
  function optionLabel(filter: CatalogueFilter, value: string): string {
    const label = optionsOf(filter).find((option) => option.value === value)?.label;
    if (label) return label;
    return filter.remoteOptions ? value.charAt(0).toUpperCase() + value.slice(1) : value;
  }

  // Number of works per option, null while unknown
  function optionCounts(
    filter: CatalogueFilter,
    facets: WorkFacets | null | undefined
  ): Record<string, number> | null {
    if (!filter.facet || !facets) return null;
    return facets[filter.facet] ?? {};
  }

  return { optionsOf, optionLabel, optionCounts };
};
