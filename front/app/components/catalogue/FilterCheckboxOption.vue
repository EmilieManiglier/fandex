<script setup lang="ts">
const {
  label,
  count = null,
  disabled = false
} = defineProps<{
  label: string;
  // Number of works matching the option, hidden while unknown
  count?: number | null;
  disabled?: boolean;
}>();
const checked = defineModel<boolean>({ required: true });
</script>

<template>
  <UCheckbox
    :model-value="checked"
    :disabled="disabled"
    :ui="{
      root: 'min-h-11 items-center rounded-lg px-2 hover:bg-gray-100/5 lg:min-h-9',
      wrapper: 'w-full',
      label: 'flex w-full items-center justify-between gap-2 text-sm'
    }"
    @update:model-value="checked = !!$event"
  >
    <template #label>
      <span>{{ label }}</span>
      <span v-if="count !== null" class="text-xs text-gray-400 tabular-nums">
        {{ count }}
      </span>
    </template>
  </UCheckbox>
</template>
