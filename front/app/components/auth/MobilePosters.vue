<script setup lang="ts">
defineProps<{ hideHeadlines?: boolean }>();
</script>

<template>
  <div class="shadow-card relative mx-auto h-68 max-w-lg rounded-3xl lg:hidden">
    <div
      v-if="!hideHeadlines"
      class="bg-secondary-800 border-secondary-500 text-secondary absolute -top-4 left-0 z-20 flex w-fit items-center gap-1 rounded-full border px-4 py-2 text-xs uppercase"
    >
      <UIcon name="lucide:clapperboard" class="h-4 w-4" />
      Votre culture, réunie
    </div>

    <div
      class="border-border absolute top-1/2 left-0 h-52 w-35 -translate-y-1/2 -rotate-6 overflow-hidden rounded-xl border md:left-10"
    >
      <img
        src="~/assets/img/poster1.webp"
        alt="Affiche du film Interstellar"
        class="h-full w-full object-cover"
      />
    </div>
    <div
      class="border-border absolute top-0 bottom-0 left-1/2 z-10 h-full w-40 -translate-x-1/2 overflow-hidden rounded-xl border"
    >
      <img
        src="~/assets/img/poster2.webp"
        alt="Affiche du manga Frieren"
        class="h-full w-full object-cover"
      />
    </div>
    <div
      class="border-border absolute top-1/2 right-0 h-52 w-35 -translate-y-1/2 rotate-5 overflow-hidden rounded-xl border md:right-8"
    >
      <img
        src="~/assets/img/poster3.webp"
        alt="Affiche de la série Silo"
        class="h-full w-full object-cover"
      />
    </div>
  </div>
</template>
