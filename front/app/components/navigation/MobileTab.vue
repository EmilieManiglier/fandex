<script lang="ts" setup>
const {
  to,
  label,
  icon,
  active = false
} = defineProps<{
  to: string;
  label: string;
  icon: string;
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
    <UIcon :name="icon" class="size-6" />
    {{ label }}
  </NuxtLink>
</template>
