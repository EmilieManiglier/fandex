<script setup lang="ts">
import type { CatalogueFilter, FilterValue, YearRange } from '~/types/catalogue';

type Chip = { id: string; label: string; icon?: string; remove: () => void };

const { search, availableFilters, filters, setFilter, removeSearch, clearAll } =
  useCatalogueFilters();
const { optionLabel } = useCatalogueFilterOptions();
const { fadeStyle } = useScrollFade(useTemplateRef('chipsList'));

function filterChips(filter: CatalogueFilter, value: FilterValue): Chip[] {
  if (!isFilterActive(filter, value)) return [];

  const format = (label: string) => (filter.chipLabel ? filter.chipLabel(label) : label);

  switch (filter.selection) {
    case 'multiple':
      return (value as string[]).map((item) => ({
        id: `${filter.key}-${item}`,
        label: format(optionLabel(filter, item)),
        remove: () =>
          setFilter(
            filter.key,
            (value as string[]).filter((other) => other !== item)
          )
      }));
    case 'range':
      return [
        {
          id: filter.key,
          label: `${filter.label} : ${formatYearRange(value as YearRange)}`,
          remove: () => setFilter(filter.key, emptyFilterValue(filter))
        }
      ];
    case 'toggle':
      return [{ id: filter.key, label: filter.label, remove: () => setFilter(filter.key, false) }];
    default:
      return [
        {
          id: filter.key,
          label: format(optionLabel(filter, value as string)),
          remove: () => setFilter(filter.key, null)
        }
      ];
  }
}

const chips = computed<Chip[]>(() => [
  ...(search.value
    ? [{ id: 'search', label: `« ${search.value} »`, icon: 'lucide:search', remove: removeSearch }]
    : []),
  ...availableFilters.value.flatMap((filter) => filterChips(filter, filters.value[filter.key]!))
]);
</script>

<template>
  <ul
    v-if="chips.length"
    ref="chipsList"
    class="no-scrollbar scroll-fade relative flex items-center gap-2 max-lg:overflow-x-auto lg:flex-wrap"
    :style="fadeStyle"
    aria-label="Filtres actifs"
  >
    <li v-for="chip in chips" :key="chip.id" class="shrink-0">
      <button
        type="button"
        class="border-border bg-surface-light hover:bg-surface flex min-h-11 items-center gap-1.5 rounded-full border py-1 pr-2 pl-3 text-sm lg:min-h-8"
        :aria-label="`Retirer le filtre ${chip.label}`"
        @click="chip.remove"
      >
        <UIcon v-if="chip.icon" :name="chip.icon" class="size-3.5 text-gray-400" />
        {{ chip.label }}
        <UIcon name="lucide:x" class="size-4 text-gray-400" />
      </button>
    </li>
    <li v-if="chips.length > 1" class="shrink-0">
      <UButton
        color="neutral"
        variant="link"
        size="sm"
        class="min-h-11 lg:min-h-8"
        @click="clearAll"
      >
        Tout effacer
      </UButton>
    </li>
  </ul>
</template>
