<script setup lang="ts">
import { ROUTES } from '~/constants/routeNames';
import { workTypeLabelPlurals, workTypes } from '~/types/work';
import HomeTrackingPreview from './HomeTrackingPreview.vue';

const { currentUser } = storeToRefs(useAuthStore());

const search = ref('');

const formatLinks = Object.values(workTypes).map((type) => ({
  label: workTypeLabelPlurals[type],
  to: { path: ROUTES.catalogue, query: { work_type: type } }
}));

function submitSearch() {
  const query = search.value.trim();
  navigateTo({ path: ROUTES.catalogue, query: query ? { search: query } : {} });
}
</script>

<template>
  <section class="app-container relative mb-24 w-full overflow-x-clip pt-32">
    <div
      class="relative mx-auto flex max-w-7xl flex-col items-center justify-between gap-12 lg:flex-row"
    >
      <div
        class="bg-primary-400/20 pointer-events-none absolute -top-84 -right-54 hidden h-162 w-162 rounded-full blur-[5rem] lg:block"
      />
      <div
        class="bg-secondary-400/10 pointer-events-none absolute -bottom-25 left-40 hidden h-162 w-162 rounded-full blur-[5rem] lg:block"
      />

      <div
        class="relative z-1 flex w-full shrink-0 flex-col items-center gap-6 max-lg:text-center lg:max-w-136 lg:items-start"
      >
        <p class="text-secondary text-sm font-bold tracking-wide uppercase">
          Films · Séries · Animés · Mangas · Manhwas
        </p>

        <h1 class="heading-1 font-bold text-balance">
          Tout ce que vous regardez et lisez,
          <span class="text-primary">au même endroit.</span>
        </h1>

        <p class="max-w-lg text-pretty text-gray-300">
          Notez vos œuvres de 0 à 10, reprenez au bon épisode ou au bon chapitre, rangez tout dans
          vos listes et soyez alerté des sorties. Une seule bibliothèque, quel que soit le format.
        </p>

        <form role="search" class="flex w-full max-w-lg gap-2" @submit.prevent="submitSearch">
          <UInput
            v-model="search"
            type="search"
            icon="lucide:search"
            size="xl"
            placeholder="Rechercher un film, une série, un manga…"
            aria-label="Rechercher une œuvre"
            class="grow"
            :ui="{ base: 'truncate pl-10! placeholder:truncate' }"
          />
          <UButton type="submit" size="xl">Rechercher</UButton>
        </form>

        <nav aria-label="Formats du catalogue" class="flex flex-wrap gap-2 max-lg:justify-center">
          <NuxtLink
            v-for="format in formatLinks"
            :key="format.label"
            :to="format.to"
            class="border-border bg-surface-light hover:border-primary hover:text-primary rounded-full border px-4 py-1.5 text-sm transition-colors"
          >
            {{ format.label }}
          </NuxtLink>
        </nav>

        <div class="flex flex-wrap items-center gap-4 max-lg:justify-center">
          <UButton
            v-if="!currentUser"
            :to="ROUTES.register"
            color="secondary"
            trailing-icon="lucide:arrow-up-right"
          >
            Créer mon compte gratuit
          </UButton>
          <UButton
            :to="ROUTES.catalogue"
            :color="currentUser ? 'primary' : 'neutral'"
            :trailing-icon="currentUser ? 'lucide:arrow-up-right' : undefined"
          >
            Explorer le catalogue
          </UButton>
        </div>

        <p class="text-sm text-gray-300">
          Gratuit, sans publicité intrusive. Vos listes vous suivent sur tous vos écrans.
        </p>
      </div>

      <div class="relative z-1 flex w-full justify-center lg:justify-end">
        <HomeTrackingPreview />
      </div>
    </div>
  </section>
</template>
