<script setup lang="ts">
import { ROUTES } from '~/constants/routeNames';
import { workTypeLabelPlurals } from '~/types/work';
import { homeFormats } from './homeContent';
</script>

<template>
  <section class="app-container mx-auto mb-24 max-w-450" aria-labelledby="home-formats-title">
    <p class="text-secondary text-balance-center mb-3 text-sm font-bold uppercase">
      Un catalogue, cinq formats
    </p>
    <h2 id="home-formats-title" class="heading-2 text-balance-center mb-4 font-bold">
      Films, séries, animés, mangas et manhwas
    </h2>
    <p class="mx-auto mb-12 max-w-2xl text-center text-pretty text-gray-300">
      Fandex réunit ce que vous regardez et ce que vous lisez. Chaque format a ses spécificités,
      Fandex les prend en compte pour suivre votre progression au plus juste.
    </p>

    <div class="grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-3 lg:gap-6">
      <article
        v-for="format in homeFormats"
        :key="format.type"
        class="border-border bg-surface-elevated flex flex-col gap-3 rounded-2xl border p-6"
      >
        <span
          class="bg-primary/10 text-primary flex size-10 items-center justify-center rounded-full"
        >
          <UIcon :name="format.icon" class="size-5" aria-hidden="true" />
        </span>
        <h3 class="heading-4 font-bold">{{ workTypeLabelPlurals[format.type] }}</h3>
        <p class="grow text-sm text-pretty text-gray-300">{{ format.description }}</p>
        <NuxtLink
          :to="{ path: ROUTES.catalogue, query: { work_type: format.type } }"
          class="text-primary flex w-fit items-center gap-1 text-sm font-semibold hover:underline"
        >
          Explorer les {{ workTypeLabelPlurals[format.type].toLowerCase() }}
          <UIcon name="lucide:arrow-right" class="size-4" aria-hidden="true" />
        </NuxtLink>
      </article>

      <div
        class="bg-brand-gradient flex flex-col justify-center gap-4 rounded-2xl p-6 sm:col-span-2 lg:col-span-1"
      >
        <p class="heading-4 font-bold">Tout le catalogue</p>
        <p class="text-sm text-pretty">
          Combinez les filtres par genre, langue, année ou note pour trouver votre prochaine œuvre.
        </p>
        <UButton :to="ROUTES.catalogue" trailing-icon="lucide:arrow-up-right" class="w-fit">
          Parcourir le catalogue
        </UButton>
      </div>
    </div>
  </section>
</template>
