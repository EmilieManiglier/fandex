<script setup lang="ts">
import type { BreadcrumbItem } from '@nuxt/ui';
import { ROUTES } from '~/constants/routeNames.ts';
import { workTypeLabelPlurals, workTypeLabels, type Work } from '~/types/work';

import Rating from './Rating.vue';
import UnitCountDate from './UnitCountDate.vue';
import WorkTrackingPanel from './WorkTrackingPanel.vue';

const props = defineProps<{ work: Work }>();

const emit = defineEmits<{
  (e: 'rating-changed'): void;
  (e: 'progress-changed', work: Work): void;
}>();

const workStatus = computed(() => {
  if (!props.work?.status) return '';

  if (props.work.status === 'finished') return 'Terminé';
  if (props.work.status === 'ongoing') return 'En cours';
  if (props.work.status === 'cancelled') return 'Annulé';
  if (props.work.status === 'upcoming') return 'À venir';

  return '';
});

const SHRINKABLE_CRUMB_UI = { item: 'min-w-0 shrink' };

const breadcrumbs = computed<BreadcrumbItem[]>(() => {
  const label = workTypeLabelPlurals[props.work.work_type];

  return [
    { label: 'Accueil', to: ROUTES.home, slot: 'home' as const },
    { label: 'Catalogue', to: ROUTES.catalogue },
    ...(label
      ? [
          {
            label,
            to: `${ROUTES.catalogue}?work_type=${props.work.work_type}`
          }
        ]
      : []),
    // A season sits under its main work
    ...(props.work.parent_work
      ? [
          {
            label: props.work.parent_work.title,
            to: `${ROUTES.catalogue}/${props.work.parent_work.slug}`,
            ui: SHRINKABLE_CRUMB_UI
          }
        ]
      : []),
    { label: props.work.title, ui: SHRINKABLE_CRUMB_UI }
  ];
});

const parentCrumb = computed(() => breadcrumbs.value.at(-2));

const breadcrumbUi = {
  root: 'rounded-full px-4 py-2.5 max-w-full',
  list: 'flex-nowrap min-w-0',
  item: 'shrink-0',
  link: 'min-w-0',
  linkLabel: 'truncate'
};
</script>

<template>
  <section class="hero">
    <div class="app-container absolute inset-x-0 top-30 z-20 py-0!">
      <NuxtLink
        v-if="parentCrumb?.to"
        :to="parentCrumb.to"
        class="bg-surface-light/90 border-border flex w-fit max-w-full items-center gap-1.5 rounded-full border px-4 py-2.5 text-xs text-gray-300 md:hidden"
      >
        <UIcon name="lucide:chevron-left" class="size-4 shrink-0" aria-hidden="true" />
        <span class="truncate">
          <span class="sr-only">Retour à </span>{{ parentCrumb.label }}
        </span>
      </NuxtLink>

      <UBreadcrumb
        :items="breadcrumbs"
        :ui="breadcrumbUi"
        class="max-md:hidden"
        separator-icon="stash:chevron-right-duotone"
      >
        <template #home>
          <UIcon name="lucide:house" class="size-4 shrink-0" aria-hidden="true" />
          <span class="sr-only">Accueil</span>
        </template>
        <template #item-label="{ item }">
          <span :title="item.label">{{ item.label }}</span>
        </template>
      </UBreadcrumb>
    </div>

    <div v-if="!work.banner" class="hero-banner bg-brand-gradient" />
    <div
      v-else
      class="hero-banner"
      :style="{ background: `url(${work.banner}) no-repeat center 42% / cover` }"
    />

    <div
      class="app-container relative z-1 grid grid-cols-1 items-start gap-x-8 gap-y-6 pt-72 md:min-h-155 md:grid-cols-[auto_minmax(0,1fr)] xl:grid-cols-[auto_minmax(0,1fr)_20rem] xl:grid-rows-[auto_auto_1fr]"
    >
      <div
        class="border-border h-50 w-35 shrink-0 overflow-hidden rounded-2xl border md:row-span-3 md:h-64 md:w-48 lg:h-80 lg:w-52 xl:row-span-2"
      >
        <WorkPoster
          :src="work.poster"
          :alt="work.title"
          width="208"
          height="320"
          class="h-full w-full object-cover"
        />
      </div>

      <div class="flex min-w-0 flex-col items-start gap-4">
        <div class="flex items-center gap-2">
          <UBadge v-if="work.work_type" :color="workTypeColor(work.work_type)">
            {{ workTypeLabels[work.work_type] }}
          </UBadge>
          <UBadge color="neutral">
            {{ workStatus }}
          </UBadge>
        </div>

        <div>
          <h1 class="heading-1 font-bold text-pretty max-md:mt-6">{{ work.title }}</h1>
          <p
            v-if="work.alternative_titles && work.alternative_titles.length"
            class="my-3 text-sm text-gray-300"
          >
            Titres alternatifs : {{ work.alternative_titles.join(' · ') }}
          </p>
        </div>
      </div>

      <WorkTrackingPanel
        :work="work"
        @progress-changed="(updated) => emit('progress-changed', updated)"
        class="md:col-start-2 xl:col-start-3 xl:row-span-3 xl:row-start-1"
      />

      <div class="flex min-w-0 flex-col items-start gap-6 md:col-start-2 md:gap-8">
        <Rating :work="work" @rating-changed="emit('rating-changed')" />

        <div class="work-facts-wrapper w-full">
          <div class="work-facts">
            <div v-if="work.episode_count" class="work-fact whitespace-nowrap">
              <span class="text-xs font-bold tracking-wider text-gray-300 uppercase">
                Nombre d'épisodes
              </span>
              <span class="text-sm">
                {{ work.episode_count }}
                <UnitCountDate
                  v-if="work.unit_count_updated_on"
                  :date="work.unit_count_updated_on"
                />
              </span>
            </div>

            <div v-if="work.chapter_count" class="work-fact whitespace-nowrap">
              <span class="text-xs font-bold tracking-wider text-gray-300 uppercase">
                Nombre de chapitres
              </span>
              <span class="text-sm">
                {{ work.chapter_count }}
                <UnitCountDate
                  v-if="work.unit_count_updated_on"
                  :date="work.unit_count_updated_on"
                />
              </span>
            </div>

            <div v-if="work.release_date || work.release_year" class="work-fact whitespace-nowrap">
              <span class="text-xs font-bold tracking-wider text-gray-300 uppercase">Sortie</span>
              <NuxtTime
                v-if="work.release_date"
                :datetime="work.release_date"
                locale="fr-FR"
                year="numeric"
                month="short"
                day="numeric"
                class="block text-sm"
              />
              <span v-else class="text-sm">{{ work.release_year }}</span>
            </div>

            <div class="work-fact">
              <span
                class="text-xs font-bold tracking-wider whitespace-nowrap text-gray-300 uppercase"
              >
                Langue d'origine
              </span>
              <span class="text-sm capitalize">
                {{ getLanguageName(work.original_language ?? '') }}
              </span>
            </div>

            <div v-if="work.genres && work.genres.length" class="work-fact work-fact-grow">
              <span class="text-xs font-bold tracking-wider text-gray-300 uppercase">Genres</span>
              <div class="flex flex-wrap gap-2">
                <UBadge v-for="genre in work.genres" :key="genre.slug" color="neutral">
                  {{ genre.name }}
                </UBadge>
              </div>
            </div>
          </div>
        </div>
      </div>

      <div
        v-if="$slots.default"
        class="min-w-0 md:col-span-2 xl:col-start-1 xl:row-start-3 xl:mt-6"
      >
        <slot />
      </div>
    </div>
  </section>
</template>

<style scoped>
.hero {
  position: relative;
  min-height: 650px;
  overflow: hidden;
  background: var(--color-surface);
}

.hero-banner {
  position: absolute;
  inset: 0 0 auto;
  height: 500px;
  margin-top: 4rem;

  &::after {
    content: '';
    position: absolute;
    inset: 0;
    pointer-events: none;
    background: linear-gradient(
      to bottom,
      color-mix(in srgb, var(--color-surface) 33%, transparent) 0%,
      color-mix(in srgb, var(--color-surface) 88%, transparent) 30%,
      var(--color-surface) 100%
    );
  }

  @media (width > 1024px) {
    margin-top: 4rem;
    height: 600px;
  }
}

.hero__poster {
  flex: 0 0 244px;
  width: 244px;
  height: 350px;
  object-fit: cover;
  border-radius: 16px;
}
</style>
