<script lang="ts" setup>
import { ROUTES } from '~/constants/routeNames';
import { workTypeLabels, type FranchiseWork, type Work } from '~/types/work';

defineProps<{ work: Work | FranchiseWork; posterClass?: string }>();
</script>

<template>
  <article class="group card-hover relative">
    <NuxtLink :to="`${ROUTES.catalogue}/${work.slug}`" class="absolute inset-0 z-20 opacity-0">
      Voir la page détail de {{ work.title }}
    </NuxtLink>

    <div class="relative h-64 overflow-hidden rounded-lg lg:h-72 xl:h-86" :class="[posterClass]">
      <slot name="action-top" />

      <UBadge
        v-if="work.work_type"
        class="absolute top-2 left-2"
        :color="workTypeColor(work.work_type)"
      >
        {{ workTypeLabels[work.work_type] }}
      </UBadge>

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
        class="font-title bg-surface-elevated border-border flex h-full w-full flex-col items-center justify-center gap-4 border text-3xl text-gray-200"
      >
        <UIcon name="streamline-freehand:movies-reel-rating" />
        Fandex
      </div>

      <div
        v-if="work.genres?.length || work.synopsis"
        class="absolute bottom-0 left-0 z-10 flex h-26 w-full flex-col justify-end bg-linear-to-t from-black via-black/75 to-transparent p-2 opacity-0 transition-opacity duration-500 group-hover:opacity-100"
      >
        <UBadge v-if="work.genres?.length" class="mb-2 w-fit rounded-full text-[0.6rem]">
          {{ work.genres?.[0]?.name }}
        </UBadge>

        <SanitizedHtml
          v-if="work.synopsis"
          :content="work.synopsis"
          class="line-clamp-3 text-xs text-white"
        />
      </div>
    </div>

    <p class="mt-2 mb-1 line-clamp-3 text-sm font-semibold">{{ work.title }}</p>

    <div v-if="work.global_rating" class="flex items-center gap-1">
      <UIcon name="i-ph-star-fill" class="text-warning h-3 w-3 shrink-0" />
      <span class="text-warning text-xs">{{ work.global_rating }}</span>
    </div>

    <p class="flex flex-wrap items-center gap-1 text-xs text-gray-400">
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
