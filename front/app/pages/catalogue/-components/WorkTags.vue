<script setup lang="ts">
import { ROUTES } from '~/constants/routeNames';
import type { Work } from '~/types/work';

defineProps<{ work: Pick<Work, 'genres' | 'keywords'> }>();

// Each tag opens the catalogue filtered on it. Keywords are compared lowercased by the API
const genreLink = (slug: string) => ({ path: ROUTES.catalogue, query: { genres: slug } });
const keywordLink = (keyword: string) => ({
  path: ROUTES.catalogue,
  query: { keywords: keyword.toLowerCase() }
});
</script>

<template>
  <div v-if="work.genres?.length || work.keywords?.length" class="flex min-w-0 flex-col gap-4">
    <div v-if="work.genres?.length" class="flex flex-col gap-2">
      <span class="text-xs font-bold tracking-wider text-gray-300 uppercase">Genres</span>
      <ul class="flex flex-wrap gap-2">
        <li v-for="genre in work.genres" :key="genre.slug">
          <NuxtLink
            :to="genreLink(genre.slug)"
            class="group rounded-md"
            :aria-label="`Voir les œuvres du genre ${genre.name}`"
          >
            <UBadge color="neutral" class="transition-opacity group-hover:opacity-80">
              {{ genre.name }}
            </UBadge>
          </NuxtLink>
        </li>
      </ul>
    </div>

    <div v-if="work.keywords?.length" class="flex flex-col gap-2">
      <span class="text-xs font-bold tracking-wider text-gray-300 uppercase">Mots-clés</span>
      <ul class="flex flex-wrap gap-2" lang="en">
        <li v-for="keyword in work.keywords" :key="keyword">
          <NuxtLink
            :to="keywordLink(keyword)"
            class="group rounded-md"
            :aria-label="`Voir les œuvres avec le mot-clé ${keyword}`"
          >
            <UBadge
              color="neutral"
              variant="outline"
              size="sm"
              class="capitalize transition-opacity group-hover:opacity-80"
            >
              {{ keyword }}
            </UBadge>
          </NuxtLink>
        </li>
      </ul>
    </div>
  </div>
</template>
