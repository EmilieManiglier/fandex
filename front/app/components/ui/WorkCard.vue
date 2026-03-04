<script lang="ts" setup>
import type { Work } from '~/types/work';
import { getCountryName } from '~/utils/languageMapper';

const props = defineProps<{ work: Work }>();
</script>

<template>
  <article>
    <div class="relative rounded-lg h-75 overflow-hidden lg:h-92">
      <img :src="work.poster" :alt="work.title" class="w-full h-full object-cover" />

      <div
        v-if="work.global_rating"
        class="absolute top-1 right-1 bg-black/50 rounded-full px-2 py-1 flex items-center gap-1"
      >
        <UIcon name="line-md:star-filled" class="size-4 text-yellow-400" />
        <span class="text-xs">{{ work.global_rating }}</span>
      </div>
    </div>

    <p class="text-sm mt-2 mb-1 font-semibold line-clamp-3">{{ work.title }}</p>
    <p class="text-(--color-description)/80 text-xs flex items-center flex-wrap gap-1">
      <NuxtTime :datetime="work.release_date" year="numeric" class="text-xs block" />
      <UIcon name="ci:dot-01-xs" />
      <span>{{ getCountryName(work.original_language) }}</span>
    </p>
  </article>
</template>
