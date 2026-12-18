<script setup lang="ts">
const lists = [
  { label: 'Favoris', icon: 'lucide:heart', active: true },
  { label: 'Vu', icon: 'lucide:circle-check', active: false }
];

const progress = { season: 2, episode: 6, total: 10 };
const rating = 8;
</script>

<template>
  <figure
    class="bg-surface-elevated/85 border-border shadow-card flex w-full max-w-md flex-col gap-5 rounded-3xl border p-6 backdrop-blur-md sm:p-8"
  >
    <figcaption class="flex flex-wrap items-center justify-between gap-2 text-xs text-gray-300">
      <span class="flex items-center gap-1.5">
        <UIcon name="lucide:sparkles" class="text-secondary size-3.5" aria-hidden="true" />
        Aperçu de votre espace
      </span>
      <span class="flex items-center gap-1">
        <UIcon name="lucide:lock" class="size-3" aria-hidden="true" />
        Réservé aux membres
      </span>
    </figcaption>

    <div class="flex items-center gap-4">
      <img
        src="~/assets/img/poster3.webp"
        alt=""
        class="h-24 w-16 shrink-0 rounded-lg object-cover"
      />
      <div class="min-w-0">
        <p class="text-secondary text-[0.65rem] font-bold tracking-wide uppercase">Série</p>
        <p class="heading-4 truncate font-bold">Silo</p>
        <p class="text-sm text-gray-300">2023 · Science-fiction · 3 saisons</p>
      </div>
    </div>

    <ul class="flex flex-wrap gap-2" aria-label="Listes">
      <li
        v-for="list in lists"
        :key="list.label"
        class="flex items-center gap-1.5 rounded-full px-3 py-1.5 text-sm"
        :class="
          list.active ? 'bg-primary/20 text-primary font-semibold' : 'bg-gray-100/5 text-gray-300'
        "
      >
        <UIcon :name="list.icon" class="size-3.5" aria-hidden="true" />
        {{ list.label }}
      </li>
    </ul>

    <div class="flex flex-col gap-1.5">
      <div class="flex items-center justify-between text-sm">
        <span class="text-gray-300">Progression</span>
        <span class="font-semibold">
          Saison {{ progress.season }} · Épisode {{ progress.episode }} / {{ progress.total }}
        </span>
      </div>
      <div class="h-2 overflow-hidden rounded-full bg-gray-100/10" aria-hidden="true">
        <div
          class="from-primary to-secondary h-full rounded-full bg-linear-to-r"
          :style="{ width: `${(progress.episode / progress.total) * 100}%` }"
        />
      </div>
    </div>

    <div class="flex items-center justify-between text-sm">
      <span class="text-gray-300">Ma note</span>
      <span class="flex items-center gap-1 font-semibold">
        <UIcon name="lucide:star" class="text-warning size-3.5" aria-hidden="true" />
        {{ rating }} / 10
      </span>
    </div>

    <div class="rounded-xl bg-gray-100/5 p-4 text-sm">
      <p class="mb-1 flex items-center gap-1 font-semibold text-gray-300">
        <UIcon name="lucide:lock" class="size-3" aria-hidden="true" />
        Note privée
      </p>
      <p class="text-pretty italic">
        « Le final de la saison 1 m’a scotché. À reprendre avec Léa. »
      </p>
    </div>
  </figure>
</template>
