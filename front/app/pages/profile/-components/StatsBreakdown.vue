<script setup lang="ts">
import EstimateMark from './EstimateMark.vue';

export type BreakdownItem = {
  key: string;
  label: string;
  minutes: number;
  // Part of the time spent on rewatches (or rereadings)
  rewatchMinutes: number;
  estimated: boolean;
};

const props = defineProps<{
  title: string;
  items: BreakdownItem[];
  // Time the shares are computed on
  totalMinutes: number;
  barClass: string;
  // "de revisionnage" or "de relecture"
  rewatchLabel: string;
}>();

const VISIBLE_COUNT = 5;

const expanded = ref(false);

const visibleItems = computed(() =>
  expanded.value ? props.items : props.items.slice(0, VISIBLE_COUNT)
);

const shareOf = (item: BreakdownItem) =>
  props.totalMinutes ? Math.min((item.minutes / props.totalMinutes) * 100, 100) : 0;
</script>

<template>
  <div>
    <p class="mb-2 text-sm font-bold text-gray-300">{{ title }}</p>

    <ul class="flex flex-col gap-2">
      <li v-for="item in visibleItems" :key="item.key" class="text-sm">
        <div class="flex items-baseline justify-between gap-2">
          <span class="truncate capitalize">{{ item.label }}</span>
          <span class="shrink-0 text-gray-300">
            <EstimateMark v-if="item.estimated" />
            {{ formatDuration(item.minutes) }}
          </span>
        </div>
        <p
          v-if="item.rewatchMinutes > 0"
          class="mt-0.5 flex items-center justify-end gap-1 text-xs text-gray-400"
        >
          <UIcon name="lucide:repeat" class="shrink-0" aria-hidden="true" />
          dont {{ formatDuration(item.rewatchMinutes) }} {{ rewatchLabel }}
        </p>
        <div class="bg-surface-elevated mt-1 h-1 overflow-hidden rounded-full">
          <div
            class="h-full rounded-full"
            :class="barClass"
            :style="{ width: `${shareOf(item)}%` }"
          />
        </div>
      </li>
    </ul>

    <UButton
      v-if="items.length > VISIBLE_COUNT"
      class="mt-2 px-0"
      size="sm"
      variant="link"
      color="neutral"
      :trailing-icon="expanded ? 'lucide:chevron-up' : 'lucide:chevron-down'"
      @click="expanded = !expanded"
    >
      {{ expanded ? 'Voir moins' : `Voir tout (${items.length})` }}
    </UButton>
  </div>
</template>
