<script setup lang="ts">
import type { BreadcrumbItem } from '@nuxt/ui';
import { ROUTES } from '~/constants/routeNames.ts';
import {
  crewJobLabels,
  workTypeLabelPlurals,
  workTypeLabels,
  type CrewJob,
  type Work
} from '~/types/work';

import Rating from './Rating.vue';
import WorkTags from './WorkTags.vue';
import UnitCountDate from './UnitCountDate.vue';
import WorkTrackingPanel from './WorkTrackingPanel.vue';

const SHRINKABLE_CRUMB_UI = { item: 'min-w-0 shrink' };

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

// The runtime of a TV show is the one of an average episode
const runtimeLabel = computed(() => {
  const { runtime, work_type } = props.work;
  if (!runtime) return null;

  return work_type === 'movie' ? formatDuration(runtime) : `${formatDuration(runtime)} / épisode`;
});

const upperFirst = (text: string) => text.charAt(0).toUpperCase() + text.slice(1);

type Fact = { label: string; value?: string | number; date?: string; countDate?: string | null };

const crewFacts = computed<Fact[]>(() =>
  (Object.keys(crewJobLabels) as CrewJob[])
    .map((job) => ({
      label: crewJobLabels[job],
      value: (props.work.crew_members ?? [])
        .filter((member) => member.job === job)
        .map((member) => member.name)
        .join(', ')
    }))
    .filter((fact) => fact.value)
);

const facts = computed<Fact[]>(() => {
  const { work } = props;
  const countDate = work.status === 'finished' ? null : work.unit_count_updated_on;
  const language = upperFirst(getLanguageName(work.original_language ?? ''));

  return [
    work.release_date && { label: 'Sortie', date: work.release_date },
    !work.release_date && work.release_year && { label: 'Sortie', value: work.release_year },
    work.episode_count && { label: 'Épisodes', value: work.episode_count, countDate },
    work.chapter_count && { label: 'Chapitres', value: work.chapter_count, countDate },
    ...crewFacts.value,
    // Unknown or unnamed language: no fact rather than a label without value
    language && { label: 'Langue d’origine', value: language }
  ].filter((fact): fact is Fact => !!fact);
});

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
    <div class="app-container absolute inset-x-0 top-20 z-20 py-0! lg:top-26">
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
      class="app-container relative z-1 grid grid-cols-1 items-start gap-x-8 gap-y-6 pt-36 md:grid-cols-[auto_minmax(0,1fr)] md:pt-46 xl:grid-cols-[auto_minmax(0,1fr)_20rem] xl:grid-rows-[auto_auto_1fr]"
    >
      <div
        class="border-border h-50 w-35 shrink-0 overflow-hidden rounded-2xl border max-md:order-1 md:h-64 md:w-48 lg:h-80 lg:w-52"
      >
        <WorkPoster
          :src="work.poster"
          :alt="work.title"
          width="208"
          height="320"
          class="h-full w-full object-cover"
        />
      </div>

      <div class="flex min-w-0 flex-col gap-6 max-md:contents md:col-start-2 md:row-start-1">
        <div class="flex min-w-0 flex-col items-start gap-4 max-md:order-2">
          <div class="flex flex-wrap items-center gap-2">
            <UBadge v-if="work.work_type" :color="workTypeColor(work.work_type)">
              {{ workTypeLabels[work.work_type] }}
            </UBadge>
            <UBadge color="neutral">
              {{ workStatus }}
            </UBadge>
            <UBadge v-if="runtimeLabel" color="neutral" icon="lucide:clock">
              {{ runtimeLabel }}
            </UBadge>
          </div>

          <div>
            <h1 class="heading-1 font-bold text-pretty">{{ work.title }}</h1>
            <p
              v-if="work.alternative_titles && work.alternative_titles.length"
              class="mt-3 text-sm text-gray-300"
            >
              Titres alternatifs : {{ work.alternative_titles.join(' · ') }}
            </p>
          </div>
        </div>

        <Rating :work="work" class="max-md:order-4" @rating-changed="emit('rating-changed')" />

        <dl class="grid grid-cols-2 gap-x-6 gap-y-4 max-md:order-5 sm:grid-cols-3">
          <div v-for="fact in facts" :key="fact.label" class="flex min-w-0 flex-col gap-1">
            <dt class="text-xs font-bold tracking-wider text-gray-300 uppercase">
              {{ fact.label }}
            </dt>
            <dd class="text-sm">
              <NuxtTime
                v-if="fact.date"
                :datetime="fact.date"
                locale="fr-FR"
                year="numeric"
                month="short"
                day="numeric"
              />
              <template v-else>{{ fact.value }}</template>
              &nbsp;
              <UnitCountDate v-if="fact.countDate" :date="fact.countDate" />
            </dd>
          </div>
        </dl>
      </div>

      <WorkTags :work="work" class="max-md:order-6 md:col-span-2 xl:hidden!" />

      <div
        class="flex min-w-0 flex-col gap-8 max-md:order-3 md:col-span-2 xl:col-span-1 xl:col-start-3 xl:row-span-3 xl:row-start-1"
      >
        <WorkTrackingPanel
          :work="work"
          @progress-changed="(updated) => emit('progress-changed', updated)"
        />

        <WorkTags :work="work" class="hidden! xl:flex!" />
      </div>

      <div
        v-if="$slots.default"
        class="min-w-0 max-md:order-7 md:col-span-2 xl:col-start-1 xl:row-start-3 xl:mt-6"
      >
        <slot />
      </div>
    </div>
  </section>
</template>

<style scoped>
.hero {
  position: relative;
  overflow: hidden;
  background: var(--color-surface);

  @media (width >= 768px) {
    min-height: 650px;
  }
}

.hero-banner {
  position: absolute;
  inset: 0 0 auto;
  height: 260px;
  margin-top: 4rem;

  &::after {
    content: '';
    position: absolute;
    inset: 0;
    pointer-events: none;
    background: linear-gradient(
      to bottom,
      color-mix(in srgb, var(--color-surface) 33%, transparent) 0%,
      color-mix(in srgb, var(--color-surface) 60%, transparent) 50%,
      var(--color-surface) 100%
    );

    @media (width >= 768px) {
      background: linear-gradient(
        to bottom,
        color-mix(in srgb, var(--color-surface) 33%, transparent) 0%,
        color-mix(in srgb, var(--color-surface) 88%, transparent) 30%,
        var(--color-surface) 100%
      );
    }
  }

  @media (width >= 768px) {
    height: 500px;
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
