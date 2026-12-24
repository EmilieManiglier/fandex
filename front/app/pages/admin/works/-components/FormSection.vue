<script setup lang="ts">
defineProps<{ id: string; title: string; description?: string }>();
</script>

<template>
  <section
    :id="id"
    :aria-labelledby="`${id}-title`"
    class="border-border bg-surface-elevated scroll-mt-28 rounded-2xl border p-4 md:p-6"
  >
    <h2 :id="`${id}-title`" class="text-lg font-bold">{{ title }}</h2>
    <p v-if="description" class="mt-1 text-sm text-gray-300">{{ description }}</p>

    <div class="mt-6 flex flex-col gap-6 md:grid md:grid-cols-2">
      <slot />
    </div>
  </section>
</template>
