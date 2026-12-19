<script setup lang="ts">
defineProps<{
  title: string;
  lastUpdate: string;
}>();
</script>

<template>
  <div class="app-container py-32">
    <div class="max-w-4xl">
      <h1 class="heading-1 font-title mb-2 font-bold">{{ title }}</h1>
      <p class="mb-12 text-sm text-gray-300">Dernière mise à jour : {{ lastUpdate }}</p>

      <div
        class="[&_a]:text-secondary [&_h2]:heading-4 flex flex-col gap-10 [&_a]:underline [&_a]:underline-offset-2 [&_a:hover]:opacity-80 [&_h2]:mb-4 [&_h2]:font-bold [&_h3]:mt-6 [&_h3]:mb-2 [&_h3]:text-lg [&_h3]:font-bold [&_li]:leading-relaxed [&_p]:leading-relaxed [&_p+p]:mt-3 [&_p+ul]:mt-3 [&_ul]:list-inside [&_ul]:list-disc [&_ul+p]:mt-3"
      >
        <slot />
      </div>
    </div>
  </div>
</template>
