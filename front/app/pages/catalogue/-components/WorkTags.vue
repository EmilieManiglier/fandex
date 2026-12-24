<script setup lang="ts">
import type { Work } from '~/types/work';

defineProps<{ work: Pick<Work, 'genres' | 'keywords'> }>();
</script>

<template>
  <div v-if="work.genres?.length || work.keywords?.length" class="flex min-w-0 flex-col gap-4">
    <div v-if="work.genres?.length" class="flex flex-col gap-2">
      <span class="text-xs font-bold tracking-wider text-gray-300 uppercase">Genres</span>
      <ul class="flex flex-wrap gap-2">
        <li v-for="genre in work.genres" :key="genre.slug">
          <UBadge color="neutral">{{ genre.name }}</UBadge>
        </li>
      </ul>
    </div>

    <div v-if="work.keywords?.length" class="flex flex-col gap-2">
      <span class="text-xs font-bold tracking-wider text-gray-300 uppercase">Mots-clés</span>
      <ul class="flex flex-wrap gap-2" lang="en">
        <li v-for="keyword in work.keywords" :key="keyword">
          <UBadge color="neutral" variant="outline" size="sm" class="capitalize">
            {{ keyword }}
          </UBadge>
        </li>
      </ul>
    </div>
  </div>
</template>
