<script setup lang="ts">
defineProps<{ hideHeadlines?: boolean; hideGradient?: boolean }>();
</script>

<template>
  <div class="hidden lg:relative lg:flex lg:h-full lg:flex-col lg:justify-between lg:gap-6">
    <div
      v-if="!hideGradient"
      class="bg-primary-400/20 pointer-events-none absolute -top-84 -right-54 h-162 w-162 rounded-full blur-[5rem]"
    />

    <div
      v-if="!hideGradient"
      class="bg-secondary-400/10 pointer-events-none absolute -bottom-50 -left-54 h-162 w-162 rounded-full blur-[5rem]"
    />

    <div
      v-if="!hideHeadlines"
      class="relative z-10 flex flex-wrap items-center justify-between gap-4"
    >
      <div
        class="bg-secondary-800 border-secondary-500 text-secondary flex w-fit items-center gap-1 rounded-full border px-4 py-2 text-xs uppercase"
      >
        <UIcon name="lucide:clapperboard" class="h-4 w-4" />
        Votre culture, réunie
      </div>

      <div class="flex items-center gap-4">
        <div class="flex items-center gap-1 text-sm font-bold text-gray-400 uppercase">
          Films
          <UIcon name="lucide:dot" class="h-4 w-4" />
          Séries
          <UIcon name="lucide:dot" class="h-4 w-4" />
          Animés
          <UIcon name="lucide:dot" class="h-4 w-4" />
          Mangas
          <UIcon name="lucide:dot" class="h-4 w-4" />
          Manhwas
        </div>

        <slot name="actions" />
      </div>
    </div>

    <div class="relative h-full min-h-155 grow">
      <div
        class="absolute top-1/2 left-1/2 h-100 w-60 -translate-x-1/2 -translate-y-1/2 2xl:h-140 2xl:w-100"
      >
        <div
          class="border-border absolute top-1/2 -left-40 h-64 w-42 -translate-y-1/2 rotate-6 overflow-hidden rounded-xl border xl:-left-50 xl:h-88 xl:w-61"
        >
          <img
            src="~/assets/img/poster1.webp"
            alt="Affiche du film Interstellar"
            class="h-full w-full object-cover"
          />
        </div>
        <div class="border-border relative z-10 h-full w-full overflow-hidden rounded-xl border">
          <img
            src="~/assets/img/poster2.webp"
            alt="Affiche du manga Frieren"
            class="h-full w-full object-cover"
          />
        </div>
        <div
          class="border-border absolute top-1/2 -right-40 h-64 w-42 -translate-y-1/2 -rotate-5 overflow-hidden rounded-xl border xl:-right-50 xl:h-88 xl:w-61"
        >
          <img
            src="~/assets/img/poster3.webp"
            alt="Affiche de la série Silo"
            class="h-full w-full object-cover"
          />
        </div>
      </div>
    </div>

    <p v-if="!hideHeadlines" class="heading-4 hidden text-center font-bold 2xl:block">
      Votre catalogue personnel, partout avec vous.
    </p>
  </div>
</template>
