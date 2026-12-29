<script setup lang="ts">
import type { WorkFacets } from '~/types/catalogue';
import { workTypeLabelPlurals, workTypes, type WorkType } from '~/types/work';
import ActiveFilterChips from './ActiveFilterChips.vue';
import FilterPill from './FilterPill.vue';
import FiltersPanel from './FiltersPanel.vue';

const { facets = null } = defineProps<{ facets?: WorkFacets | null }>();

const {
  scope,
  selectedWorkTypes,
  toggleWorkType,
  clearWorkTypes,
  sort,
  sortOptions,
  setSort,
  availableFilters,
  filters,
  activeCount,
  setFilter
} = useCatalogueFilters();
const { optionsOf, optionCounts, optionLabel } = useCatalogueFilterOptions();
// The header hides while scrolling down once the bar is stuck: the bar then sticks to the top of the screen
const { isHeaderHidden, trackStickyBar } = useHeaderVisibility();
trackStickyBar(useTemplateRef('toolbar'));
const { $viewport } = useNuxtApp();

const { currentUser } = storeToRefs(useAuthStore());

// The works of a list are shown whatever the preferences
const isHiddenByPreferences = (type: WorkType) =>
  !scope && !!currentUser.value && isWorkTypeHidden(currentUser.value.hidden_content, type);

const isMobile = computed(() => $viewport.isLessThan('desktop'));

const { fadeStyle: typeTabsFade } = useScrollFade(useTemplateRef('typeTabs'));
const { fadeStyle: pinnedFiltersFade } = useScrollFade(useTemplateRef('pinnedFiltersRow'));
const panelOpen = ref(false);
const panelSection = ref<string | null>(null);

const pinnedFilters = computed(() => availableFilters.value.filter((filter) => filter.pinned));
const otherFilters = computed(() => availableFilters.value.filter((filter) => !filter.pinned));
const panelFilters = computed(() => {
  if (!isMobile.value) return otherFilters.value;

  const shortcutFilter = availableFilters.value.find((filter) => filter.key === panelSection.value);
  return shortcutFilter ? [shortcutFilter] : availableFilters.value;
});
const otherActiveCount = computed(
  () =>
    otherFilters.value.filter((filter) => isFilterActive(filter, filters.value[filter.key]!)).length
);

const typeTabs = computed(() => {
  const counts = facets?.work_types;

  return [
    { value: null, label: 'Tout', count: null, hidden: false },
    ...Object.values(workTypes).map((type: WorkType) => ({
      value: type,
      label: workTypeLabelPlurals[type],
      count: counts ? (counts[type] ?? 0) : null,
      hidden: isHiddenByPreferences(type)
    }))
  ];
});

type TypeTab = (typeof typeTabs.value)[number];

// Tooltip of a work type hidden by the preferences: opened on hover, focus, or tap (no hover on touch screens)
const openTooltip = ref<string | null>(null);

const hiddenTypeMessage = (label: string) =>
  `Vous avez masqué les ${label.toLowerCase()}. Réactivez-les depuis votre profil, dans « Mes préférences ».`;

const hiddenTypeDescriptionId = (type: WorkType | null) => `hidden-work-type-${type}`;

// "Tout" is selected when no type is: the types add up, "Tout" clears them
const isTabSelected = (tab: TypeTab) =>
  tab.value ? selectedWorkTypes.value.includes(tab.value) : !selectedWorkTypes.value.length;

// A selected tab stays enabled, so that the user can see and unselect it
const isTabDisabled = (tab: TypeTab) => tab.count === 0 && !isTabSelected(tab);

function selectTab(tab: TypeTab) {
  if (!isTabDisabled(tab)) {
    if (tab.value) toggleWorkType(tab.value);
    else clearWorkTypes();
    return;
  }

  if (tab.hidden) openTooltip.value = tab.label;
}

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
    ref="toolbar"
    class="bg-surface border-border sticky z-40 flex flex-col gap-3 border-b py-3 transition-[top] duration-300"
    :class="[
      scope
        ? 'max-lg:mx-[calc(var(--app-container-padding)*-1)] max-lg:px-(--app-container-padding)'
        : 'mx-[calc(var(--app-container-padding)*-1)] px-(--app-container-padding)',
      isHeaderHidden
        ? 'top-[env(safe-area-inset-top)]'
        : 'top-[calc(4.0625rem+env(safe-area-inset-top))]'
    ]"
  >
    <div class="mb-2 flex items-center gap-3">
      <div
        ref="typeTabs"
        class="no-scrollbar scroll-fade relative flex grow gap-1 overflow-x-auto"
        :style="typeTabsFade"
        role="group"
        aria-label="Type d'œuvre"
      >
        <UTooltip
          v-for="tab in typeTabs"
          :key="tab.label"
          :open="openTooltip === tab.label"
          :disabled="!tab.hidden"
          :text="hiddenTypeMessage(tab.label)"
          :delay-duration="0"
          disable-closing-trigger
          :content="{ side: 'top' }"
          @update:open="openTooltip = $event ? tab.label : null"
        >
          <button
            type="button"
            class="flex shrink-0 items-center gap-1.5 rounded-full px-4 py-2 text-sm whitespace-nowrap transition-colors aria-disabled:cursor-not-allowed aria-disabled:opacity-40 aria-disabled:hover:bg-transparent"
            :class="
              isTabSelected(tab)
                ? 'bg-primary-strong font-bold text-white'
                : 'hover:bg-surface-light text-gray-300'
            "
            :aria-pressed="isTabSelected(tab)"
            :aria-disabled="isTabDisabled(tab) || undefined"
            :aria-describedby="tab.hidden ? hiddenTypeDescriptionId(tab.value) : undefined"
            @click="selectTab(tab)"
          >
            {{ tab.label }}
            <span
              v-if="tab.count !== null"
              class="text-xs tabular-nums opacity-70"
              :title="formatExactCount(tab.count)"
            >
              <span aria-hidden="true">{{ formatCompactCount(tab.count) }}</span>
              <span class="sr-only">{{ formatExactCount(tab.count) }}</span>
            </span>
          </button>
        </UTooltip>

        <template v-for="tab in typeTabs" :key="`description-${tab.label}`">
          <span v-if="tab.hidden" :id="hiddenTypeDescriptionId(tab.value)" class="sr-only">
            {{ hiddenTypeMessage(tab.label) }}
          </span>
        </template>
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
        :color="scope ? 'neutral' : 'primary'"
        :variant="scope ? 'outline' : 'solid'"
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

      <div
        ref="pinnedFiltersRow"
        class="no-scrollbar scroll-fade relative flex gap-2 overflow-x-auto"
        :style="pinnedFiltersFade"
      >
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
      :facets="facets"
      :initial-section="panelSection"
      :bottom-sheet="isMobile"
    />
  </div>
</template>
