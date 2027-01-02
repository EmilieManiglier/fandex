<script setup lang="ts">
import { ROUTES } from '~/constants/routeNames';
import type { Work } from '~/types/work';

defineProps<{ work: Pick<Work, 'genres' | 'keywords'> }>();

// From md up, the first tags are shown inline and the other ones in a popover. Narrower, all of them scroll
const INLINE_COUNT = 3;

// Each tag opens the catalogue filtered on it. Keywords are compared lowercased by the API
const genreLink = (slug: string) => ({ path: ROUTES.catalogue, query: { genres: slug } });
const keywordLink = (keyword: string) => ({
  path: ROUTES.catalogue,
  query: { keywords: keyword.toLowerCase() }
});

const genreClass =
  'border-primary-400/60 bg-surface/85 text-primary-300 hover:bg-primary-800 inline-flex h-11 items-center rounded-full border px-3 text-sm font-medium whitespace-nowrap transition-colors md:h-8';
const keywordClass =
  'inline-flex h-11 items-center text-sm whitespace-nowrap text-gray-200 hover:underline md:h-8';
const moreClass =
  'border-primary-400/60 bg-primary-800 text-primary-300 hover:bg-primary-700 h-8 border cursor-pointer rounded-full px-3 text-sm font-semibold transition-colors max-md:hidden';
const rowClass =
  'no-scrollbar flex min-w-0 items-center overflow-x-auto max-md:-mx-4 max-md:px-4 md:flex-wrap md:overflow-visible';
</script>

<template>
  <div
    v-if="work.genres?.length || work.keywords?.length"
    class="flex min-w-0 flex-col gap-1 md:gap-2.5"
  >
    <div v-if="work.genres?.length" class="flex min-w-0 items-center gap-x-3">
      <span class="w-19 shrink-0 text-sm text-gray-300 max-md:sr-only">Genres</span>
      <ul class="gap-2" :class="rowClass">
        <li
          v-for="(genre, index) in work.genres"
          :key="genre.slug"
          :class="{ 'md:hidden': index >= INLINE_COUNT }"
        >
          <NuxtLink
            :to="genreLink(genre.slug)"
            :class="genreClass"
            :aria-label="`Voir les œuvres du genre ${genre.name}`"
          >
            {{ genre.name }}
          </NuxtLink>
        </li>
        <li v-if="work.genres.length > INLINE_COUNT" class="max-md:hidden">
          <UPopover :content="{ align: 'start', sideOffset: 6 }">
            <button
              type="button"
              :class="moreClass"
              :aria-label="`Afficher les ${work.genres.length} genres`"
            >
              +{{ work.genres.length - INLINE_COUNT }}
            </button>
            <template #content>
              <ul class="flex max-w-md flex-wrap gap-x-3 gap-y-2 p-4">
                <li v-for="genre in work.genres" :key="genre.slug">
                  <NuxtLink :to="genreLink(genre.slug)" :class="genreClass">
                    {{ genre.name }}
                  </NuxtLink>
                </li>
              </ul>
            </template>
          </UPopover>
        </li>
      </ul>
    </div>

    <div v-if="work.keywords?.length" class="flex min-w-0 items-center gap-x-3">
      <span class="w-19 shrink-0 text-sm text-gray-300 max-md:sr-only">Mots-clés</span>
      <ul class="gap-4 md:gap-3.5" :class="rowClass" lang="en">
        <li
          v-for="(keyword, index) in work.keywords"
          :key="keyword"
          :class="{ 'md:hidden': index >= INLINE_COUNT }"
        >
          <NuxtLink
            :to="keywordLink(keyword)"
            :class="keywordClass"
            :aria-label="`Voir les œuvres avec le mot-clé ${keyword}`"
          >
            #{{ keyword }}
          </NuxtLink>
        </li>
        <li v-if="work.keywords.length > INLINE_COUNT" class="max-md:hidden" lang="fr">
          <UPopover :content="{ align: 'start', sideOffset: 6 }">
            <button
              type="button"
              :class="moreClass"
              :aria-label="`Afficher les ${work.keywords.length} mots-clés`"
            >
              +{{ work.keywords.length - INLINE_COUNT }}
            </button>
            <template #content>
              <ul class="flex max-w-md flex-wrap gap-x-3.5 gap-y-1 p-4" lang="en">
                <li v-for="keyword in work.keywords" :key="keyword">
                  <NuxtLink :to="keywordLink(keyword)" :class="keywordClass">
                    #{{ keyword }}
                  </NuxtLink>
                </li>
              </ul>
            </template>
          </UPopover>
        </li>
      </ul>
    </div>
  </div>
</template>
