<script lang="ts" setup>
import { workTypeLabelPlurals, workTypes, type WorkType } from '~/types/work';

const selectedType = defineModel<WorkType | null>({ default: null });

const typeFilters = [
  { value: null, label: 'Tout' },
  ...Object.values(workTypes).map((type) => ({ value: type, label: workTypeLabelPlurals[type] }))
];
</script>

<template>
  <div
    class="no-scrollbar flex shrink-0 gap-2 overflow-x-auto"
    role="group"
    aria-label="Filtrer par type de média"
  >
    <button
      v-for="filter in typeFilters"
      :key="filter.label"
      type="button"
      class="shrink-0 rounded-full border px-3 py-1.5 text-sm whitespace-nowrap transition-colors"
      :class="
        selectedType === filter.value
          ? 'bg-primary-strong border-primary-strong font-bold text-white'
          : 'border-border bg-surface-light hover:bg-surface text-gray-300'
      "
      :aria-pressed="selectedType === filter.value"
      @click="selectedType = filter.value"
    >
      {{ filter.label }}
    </button>
  </div>
</template>
