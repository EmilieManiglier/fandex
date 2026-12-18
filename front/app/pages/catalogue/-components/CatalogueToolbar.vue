<script setup lang="ts">
import { CONTENT_LANGUAGES } from '~/constants/contentPreferences';
import type { WorkFacets } from '~/types/catalogue';
import { workTypeLabelPlurals, workTypes, type WorkType } from '~/types/work';
import ActiveFilterChips from './ActiveFilterChips.vue';
import FilterPill from './FilterPill.vue';
import FiltersPanel from './FiltersPanel.vue';

const { facets = null } = defineProps<{ facets?: WorkFacets | null }>();

const {
  workType,
  setWorkType,
  sort,
  sortOptions,
  setSort,
  availableFilters,
  filters,
  activeCount,
  setFilter
} = useCatalogueFilters();
const { optionsOf, optionCounts, optionLabel } = useCatalogueFilterOptions();
// On mobile, the header hides while scrolling down: the bar then sticks to the top of the screen
const { isHeaderHidden } = useHeaderVisibility();
const { $viewport } = useNuxtApp();

const { currentUser } = storeToRefs(useAuthStore());

// A work type is hidden when the user hides all its languages from their profile
const isHiddenByPreferences = (type: WorkType) =>
  (currentUser.value?.hidden_content[type]?.length ?? 0) >= CONTENT_LANGUAGES.length;

const isMobile = computed(() => $viewport.isLessThan('desktop'));
const panelOpen = ref(false);
const panelSection = ref<string | null>(null);

const pinnedFilters = computed(() => availableFilters.value.filter((filter) => filter.pinned));
const otherFilters = computed(() => availableFilters.value.filter((filter) => !filter.pinned));
// On desktop, the pinned filters have their pill: the panel only holds the other ones
const panelFilters = computed(() => (isMobile.value ? availableFilters.value : otherFilters.value));
const otherActiveCount = computed(
  () =>
    otherFilters.value.filter((filter) => isFilterActive(filter, filters.value[filter.key]!)).length
);

const typeTabs = computed(() => {
  const counts = facets?.work_types;
  const total = counts ? Object.values(counts).reduce((sum, count) => sum + (count ?? 0), 0) : null;

  return [
    { value: null, label: 'Tout', count: total, hidden: false },
    ...Object.values(workTypes).map((type: WorkType) => ({
      value: type,
      label: workTypeLabelPlurals[type],
      count: counts ? (counts[type] ?? 0) : null,
      hidden: isHiddenByPreferences(type)
    }))
  ];
});

const sortItems = computed(() =>
  sortOptions.value.map((option) => ({ label: option.label, value: option.value }))
);

function openPanel(section: string | null = null) {
  panelSection.value = section;
  panelOpen.value = true;
}

function pinnedSummary(key: string): string | null {
  const filter = availableFilters.value.find((item) => item.key === key)!;
  return summarizeFilterValue(filter, filters.value[key]!, (value) => optionLabel(filter, value));
}

const activeLabel = computed(() => (activeCount.value ? ` (${activeCount.value})` : ''));
</script>

<template>
  <div
    class="bg-surface border-border xs:-mx-12 xs:px-12 sticky top-16.25 z-40 -mx-6 flex flex-col gap-3 border-b px-6 py-3 transition-[top] duration-300"
    :class="{ 'max-lg:top-0': isHeaderHidden }"
  >
    <div class="flex items-center gap-3">
      <div
        class="no-scrollbar flex grow gap-1 overflow-x-auto"
        role="group"
        aria-label="Type d'œuvre"
      >
        <UTooltip
          v-for="tab in typeTabs"
          :key="tab.label"
          :disabled="!tab.hidden"
          :text="`Vous avez masqué les ${tab.label.toLowerCase()}. Réactivez-les depuis votre profil, dans « Mes informations ».`"
          :delay-duration="0"
          :content="{ side: 'top' }"
        >
          <span class="flex shrink-0">
            <button
              type="button"
              class="flex min-h-11 shrink-0 items-center gap-1.5 rounded-full px-3 text-sm whitespace-nowrap transition-colors disabled:cursor-not-allowed disabled:opacity-40 lg:min-h-9"
              :class="
                workType === tab.value
                  ? 'bg-primary-strong font-bold text-white'
                  : 'hover:bg-surface-light text-gray-300'
              "
              :aria-pressed="workType === tab.value"
              :disabled="tab.count === 0 && workType !== tab.value"
              @click="setWorkType(tab.value)"
            >
              {{ tab.label }}
              <span v-if="tab.count !== null" class="text-xs tabular-nums opacity-70">
                {{ tab.count }}
              </span>
            </button>
          </span>
        </UTooltip>
      </div>

      <USelect
        :model-value="sort"
        :items="sortItems"
        icon="lucide:arrow-down-wide-narrow"
        aria-label="Trier les œuvres"
        class="hidden w-56 shrink-0 lg:flex"
        :ui="{ base: 'pl-9!' }"
        @update:model-value="setSort($event as string)"
      />
    </div>

    <div class="hidden flex-wrap items-center gap-2 lg:flex">
      <FilterPill
        v-for="filter in pinnedFilters"
        :key="filter.key"
        :filter="filter"
        :value="filters[filter.key]!"
        :options="optionsOf(filter)"
        :counts="optionCounts(filter, facets)"
        @change="setFilter(filter.key, $event)"
      />

      <button
        v-if="otherFilters.length"
        type="button"
        class="border-border bg-surface-light hover:bg-surface flex h-10 items-center gap-2 rounded-full border px-4 text-sm"
        aria-haspopup="dialog"
        @click="openPanel()"
      >
        <UIcon name="lucide:sliders-horizontal" class="size-4" />
        Tous les filtres
        <span
          v-if="otherActiveCount"
          class="bg-primary-strong min-w-5 rounded-full px-1.5 text-center text-xs leading-5 font-bold text-white"
        >
          {{ otherActiveCount }}
        </span>
      </button>
    </div>

    <div class="flex items-center gap-2 lg:hidden">
      <UButton
        color="primary"
        icon="lucide:sliders-horizontal"
        class="min-h-11 shrink-0"
        aria-haspopup="dialog"
        @click="openPanel()"
      >
        Filtres{{ activeLabel }}
      </UButton>

      <USelect
        :model-value="sort"
        :items="sortItems"
        icon="lucide:arrow-down-wide-narrow"
        aria-label="Trier les œuvres"
        class="size-11 shrink-0"
        :ui="{
          base: 'size-11 p-0!',
          leading: 'ps-3.5',
          value: 'sr-only',
          trailing: 'hidden',
          content: 'min-w-56'
        }"
        @update:model-value="setSort($event as string)"
      />

      <div class="no-scrollbar flex gap-2 overflow-x-auto">
        <button
          v-for="filter in pinnedFilters"
          :key="filter.key"
          type="button"
          class="flex min-h-11 shrink-0 items-center gap-1 rounded-full border px-3 text-sm whitespace-nowrap"
          :class="
            pinnedSummary(filter.key)
              ? 'bg-primary-strong/15 border-primary text-primary font-semibold'
              : 'border-border bg-surface-light text-gray-100'
          "
          aria-haspopup="dialog"
          @click="openPanel(filter.key)"
        >
          {{ pinnedSummary(filter.key) ?? filter.label }}
          <UIcon name="lucide:chevron-down" class="size-4" />
        </button>
      </div>
    </div>

    <div class="hidden lg:block">
      <ActiveFilterChips />
    </div>

    <FiltersPanel
      v-model:open="panelOpen"
      :filters="panelFilters"
      :initial-section="panelSection"
      :bottom-sheet="isMobile"
    />
  </div>
</template>
