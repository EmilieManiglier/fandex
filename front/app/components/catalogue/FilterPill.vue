<script setup lang="ts">
import type { CatalogueFilter, FilterOption, FilterValue } from '~/types/catalogue';
import FilterControl from './FilterControl.vue';

const {
  filter,
  value,
  options,
  counts = null
} = defineProps<{
  filter: CatalogueFilter;
  value: FilterValue;
  options: FilterOption[];
  counts?: Record<string, number> | null;
}>();
const emit = defineEmits<{ change: [value: FilterValue] }>();

const summary = computed(() =>
  summarizeFilterValue(
    filter,
    value,
    (optionValue) => options.find((option) => option.value === optionValue)?.label ?? optionValue
  )
);
</script>

<template>
  <UPopover :content="{ align: 'start', sideOffset: 8 }">
    <button
      type="button"
      class="flex h-10 items-center gap-2 rounded-full border px-4 text-sm whitespace-nowrap transition-colors"
      :class="
        summary
          ? 'bg-primary-strong/15 border-primary text-primary font-semibold'
          : 'border-border bg-surface-light hover:bg-surface text-gray-100'
      "
    >
      {{ filter.label }}
      <span v-if="summary" class="max-w-40 truncate font-normal">: {{ summary }}</span>
      <UIcon name="lucide:chevron-down" class="size-4" />
    </button>

    <template #content>
      <div class="w-72 p-3">
        <div class="mb-2 flex items-center justify-between">
          <p class="text-sm font-bold">{{ filter.label }}</p>
          <UButton
            v-if="summary"
            color="neutral"
            variant="link"
            size="xs"
            @click="emit('change', emptyFilterValue(filter))"
          >
            Effacer
          </UButton>
        </div>
        <p v-if="filter.description" class="mb-2 text-xs text-gray-300">{{ filter.description }}</p>

        <div class="max-h-72 overflow-y-auto">
          <FilterControl
            :model-value="value"
            :filter="filter"
            :options="options"
            :counts="counts"
            @update:model-value="emit('change', $event)"
          />
        </div>
      </div>
    </template>
  </UPopover>
</template>
