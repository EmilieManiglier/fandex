<script setup lang="ts">
import type { ScreenControl } from '~/types/installGuide';

const props = withDefaults(
  defineProps<{
    control: ScreenControl;
    // `icon` for toolbar buttons, `row` for menu items, `text` for menu bar entries, `button` for dialogs
    variant?: 'icon' | 'row' | 'text' | 'button';
  }>(),
  { variant: 'icon' }
);

const variantClasses = computed(
  () =>
    ({
      icon: 'size-5 justify-center rounded-md',
      row: 'w-full gap-2 rounded-md px-2 py-1.5',
      text: 'rounded px-1.5 py-0.5',
      button: 'rounded-md px-2.5 py-1 font-bold'
    })[props.variant]
);
</script>

<template>
  <span
    class="relative flex shrink-0 items-center"
    :class="[
      variantClasses,
      control.highlighted
        ? 'bg-secondary-400/20 text-secondary ring-secondary-400 z-10 ring-2'
        : variant === 'button'
          ? 'text-primary'
          : 'text-gray-300'
    ]"
  >
    <UIcon
      v-if="control.icon && variant !== 'text' && variant !== 'button'"
      :name="control.icon"
      class="shrink-0"
      :class="variant === 'icon' ? 'size-3.5' : 'size-3'"
    />
    <span v-if="variant !== 'icon'" class="truncate">{{ control.label }}</span>

    <template v-if="control.highlighted">
      <span
        class="ring-secondary-400 pointer-events-none absolute inset-0 rounded-[inherit] ring-2 motion-safe:animate-ping"
      />
      <UIcon
        name="lucide:pointer"
        class="pointer-events-none absolute -right-1.5 -bottom-3 size-4 fill-white text-gray-900 drop-shadow"
      />
    </template>
  </span>
</template>
