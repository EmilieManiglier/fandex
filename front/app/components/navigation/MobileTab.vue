<script lang="ts" setup>
const {
  to,
  label,
  icon,
  badge = null,
  active = false
} = defineProps<{
  to: string;
  label: string;
  icon: string;
  badge?: number | null;
  active?: boolean;
}>();
</script>

<template>
  <NuxtLink
    :to="to"
    class="flex h-full flex-col items-center justify-center gap-1 text-[0.7rem]"
    :class="active ? 'text-primary font-bold' : 'text-gray-300'"
    :aria-current="active ? 'page' : undefined"
  >
    <span class="relative">
      <UIcon :name="icon" class="size-6" />
      <span
        v-if="badge"
        class="bg-secondary text-ink absolute -top-1.5 -right-2.5 min-w-4 rounded-full px-1 text-center text-[0.625rem] leading-4 font-bold"
      >
        {{ badge }}
        <span class="sr-only">listes</span>
      </span>
    </span>
    {{ label }}
  </NuxtLink>
</template>
