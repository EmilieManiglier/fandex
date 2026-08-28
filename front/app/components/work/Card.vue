<script lang="ts" setup>
import { ROUTES } from '~/constants/routeNames';
import { workTypes, type FranchiseWork, type Work } from '~/types/work';

const props = defineProps<{ work: Work | FranchiseWork; posterClass?: string }>();

const workShowLink = computed(() => {
  switch (props.work.work_type) {
    case workTypes.MOVIE:
      return `${ROUTES.movies}/${props.work.slug}`;
    case workTypes.SERIE:
      return `${ROUTES.series}/${props.work.slug}`;
    case workTypes.ANIME:
      return `${ROUTES.animes}/${props.work.slug}`;
    case workTypes.MANGA:
      return `${ROUTES.mangas}/${props.work.slug}`;
    default:
      return '#';
  }
});
</script>

<template>
  <article class="group card-hover relative">
    <NuxtLink :to="workShowLink" class="absolute inset-0 z-20 opacity-0">
      Voir la page détail de {{ work.title }}
    </NuxtLink>

    <div class="relative h-64 overflow-hidden rounded-lg" :class="[posterClass]">
      <slot name="action-top" />

      <NuxtImg
        v-if="work.poster"
        :src="work.poster"
        :alt="work.title"
        loading="lazy"
        width="300"
        height="450"
        class="h-full w-full object-cover transition-transform duration-500 group-hover:scale-110"
      />

      <div
        v-else
        class="flex h-full w-full items-center justify-center bg-(--color-description)/10 text-3xl text-(--color-description)"
      >
        Fandex
      </div>

      <div
        v-if="work.global_rating"
        class="absolute top-1 right-1 flex items-center gap-1 rounded-full bg-black/50 px-2 py-1"
      >
        <UIcon name="line-md:star-filled" class="size-4 text-yellow-400" />
        <span class="text-xs text-white">{{ work.global_rating }}</span>
      </div>

      <div
        class="absolute bottom-0 left-0 z-10 flex h-26 w-full flex-col justify-end bg-linear-to-t from-black via-black/75 to-transparent p-2 opacity-0 transition-opacity duration-500 group-hover:opacity-100"
      >
        <UBadge v-if="work.genres?.length" class="mb-2 w-fit rounded-full text-[0.6rem]">
          {{ work.genres?.[0]?.name }}
        </UBadge>
        <!-- <span v-if="work.synopsis" class="line-clamp-3 text-xs text-white">
          {{ work.synopsis }}
        </span> -->
        <SanitizedHtml
          v-if="work.synopsis"
          :content="work.synopsis"
          class="line-clamp-3 text-xs text-white"
        />
      </div>
    </div>

    <p class="mt-2 mb-1 line-clamp-3 text-sm font-semibold">{{ work.title }}</p>

    <p class="flex flex-wrap items-center gap-1 text-xs text-(--color-description)/80">
      <NuxtTime
        v-if="work.release_date"
        :datetime="work.release_date"
        year="numeric"
        class="block text-xs"
      />
      <UIcon
        v-if="work.release_date && getCountryName(work.original_language ?? '')"
        name="ci:dot-01-xs"
      />
      <span>{{ getCountryName(work.original_language ?? '') }}</span>
    </p>
  </article>
</template>
