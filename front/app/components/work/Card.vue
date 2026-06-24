<script lang="ts" setup>
import { workTypes, type FranchiseWork, type Work } from '~/types/work';
import { getCountryName } from '~/utils/languageMapper';

const props = defineProps<{ work: Work | FranchiseWork; posterClass?: string }>();

const workShowLink = computed(() => {
  switch (props.work.work_type) {
    case workTypes.MOVIE:
      return `/films/${props.work.slug}`;
    case workTypes.SERIE:
      return `/series/${props.work.slug}`;
    case workTypes.ANIME:
      return `/animes/${props.work.slug}`;
    case workTypes.MANGA:
      return `/mangas/${props.work.slug}`;
    default:
      return '#';
  }
});
</script>

<template>
  <article class="group card-hover relative">
    <NuxtLink :to="workShowLink" class="absolute opacity-0 inset-0 z-20">
      Voir la page détail de {{ work.title }}
    </NuxtLink>
    <div class="relative rounded-lg h-64 overflow-hidden" :class="[posterClass]">
      <NuxtImg
        v-if="work.poster"
        :src="work.poster"
        :alt="work.title"
        loading="lazy"
        width="300"
        height="450"
        class="transition-transform duration-500 group-hover:scale-110 w-full h-full object-cover"
      />

      <div
        v-else
        class="w-full h-full bg-(--color-description)/10 flex items-center justify-center text-(--color-description) text-3xl"
      >
        Fandex
      </div>

      <div
        v-if="work.global_rating"
        class="absolute top-1 right-1 bg-black/50 rounded-full px-2 py-1 flex items-center gap-1"
      >
        <UIcon name="line-md:star-filled" class="size-4 text-yellow-400" />
        <span class="text-xs text-white">{{ work.global_rating }}</span>
      </div>

      <div
        class="absolute bottom-0 left-0 w-full h-26 z-10 bg-linear-to-t from-black via-black/75 to-transparent p-2 opacity-0 group-hover:opacity-100 transition-opacity duration-500"
      >
        <UBadge v-if="work.genres?.length" class="text-[0.6rem] rounded-full mb-2">
          {{ work.genres?.[0]?.name }}
        </UBadge>
        <span class="line-clamp-3 text-xs text-white">{{ work.synopsis }}</span>
      </div>
    </div>

    <p class="text-sm mt-2 mb-1 font-semibold line-clamp-3">{{ work.title }}</p>

    <p class="text-(--color-description)/80 text-xs flex items-center flex-wrap gap-1">
      <NuxtTime
        v-if="work.release_date"
        :datetime="work.release_date"
        year="numeric"
        class="text-xs block"
      />
      <UIcon
        v-if="work.release_date && getCountryName(work.original_language ?? '')"
        name="ci:dot-01-xs"
      />
      <span>{{ getCountryName(work.original_language ?? '') }}</span>
    </p>
  </article>
</template>
