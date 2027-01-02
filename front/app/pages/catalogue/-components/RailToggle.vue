<script setup lang="ts">
defineProps<{ controls: string; desktop?: boolean }>();

const showAll = defineModel<boolean>({ required: true });
</script>

<template>
  <button
    type="button"
    class="text-primary h-11 shrink-0 cursor-pointer self-start text-sm font-semibold whitespace-nowrap hover:underline max-md:self-end"
    :class="{ 'md:hidden': !desktop }"
    :aria-expanded="showAll"
    :aria-controls="controls"
    @click="showAll = !showAll"
  >
    {{ showAll ? 'Réduire' : 'Tout afficher' }}
  </button>
</template>
