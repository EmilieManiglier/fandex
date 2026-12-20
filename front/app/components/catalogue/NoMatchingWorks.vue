<script setup lang="ts">
// Shown when no work matches the filters, with the filter whose removal brings back the most works
const { message, blockingFilter = null } = defineProps<{
  message: string;
  blockingFilter?: { label: string; count: string; remove: () => void } | null;
}>();
</script>

<template>
  <div class="mt-12 flex flex-col items-center gap-4 text-center" role="status">
    <p class="text-gray-300">{{ message }}</p>
    <UButton v-if="blockingFilter" color="primary" variant="outline" @click="blockingFilter.remove">
      {{ blockingFilter.label }}
      <span class="font-normal text-gray-300">· {{ blockingFilter.count }}</span>
    </UButton>
    <slot />
  </div>
</template>
