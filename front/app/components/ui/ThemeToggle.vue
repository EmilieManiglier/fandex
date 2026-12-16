<script setup lang="ts">
const colorMode = useColorMode();

const isDark = computed(() => colorMode.value === 'dark');
const label = computed(() => (isDark.value ? 'Activer le thème clair' : 'Activer le thème sombre'));

// Setting the preference persists the choice in localStorage (see `colorMode` in nuxt.config.ts)
function toggleTheme() {
  colorMode.preference = isDark.value ? 'light' : 'dark';
}
</script>

<template>
  <ClientOnly>
    <UButton
      color="neutral"
      variant="ghost"
      :icon="isDark ? 'lucide:sun' : 'lucide:moon'"
      :aria-label="label"
      :title="label"
      class="shrink-0"
      :ui="{ base: 'rounded-full w-12 h-12' }"
      @click="toggleTheme"
    />

    <template #fallback>
      <span class="block h-12 w-12 shrink-0" aria-hidden="true" />
    </template>
  </ClientOnly>
</template>
