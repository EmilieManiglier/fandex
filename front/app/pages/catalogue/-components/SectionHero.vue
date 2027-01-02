<script setup lang="ts">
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

// A season leads back to its main work, any other work to the catalogue of its type
const backLink = computed(() => {
  const { parent_work, work_type } = props.work;
  if (parent_work)
    return { label: parent_work.title, to: `${ROUTES.catalogue}/${parent_work.slug}` };

  const label = workTypeLabelPlurals[work_type];
  return label
    ? { label, to: `${ROUTES.catalogue}?work_type=${work_type}` }
    : { label: 'Catalogue', to: ROUTES.catalogue };
});

const secondaryBadgeUi = {
  base: 'rounded-lg! h-7 px-3! text-sm! font-medium! bg-surface/85 border-gray-100/25 text-gray-100'
};
</script>

<template>
  <section class="hero">
    <div v-if="!work.banner" class="hero-banner bg-brand-gradient" />
    <div
      v-else
      class="hero-banner"
      :style="{ background: `url(${work.banner}) no-repeat center 42% / cover` }"
    />

    <div class="app-container work-page-container relative z-1 pt-20! pb-0! lg:pt-24!">
      <nav aria-label="Fil d’Ariane">
        <NuxtLink
          :to="backLink.to"
          class="inline-flex min-h-11 max-w-full items-center gap-1.5 text-sm text-gray-200 hover:underline"
        >
          <UIcon name="lucide:chevron-left" class="size-4 shrink-0" aria-hidden="true" />
          <span class="truncate"><span class="sr-only">Retour à </span>{{ backLink.label }}</span>
        </NuxtLink>
      </nav>

      <div
        class="mt-2 grid grid-cols-[7.75rem_minmax(0,1fr)] items-end gap-x-4 gap-y-5 md:grid-cols-[clamp(220px,21vw,300px)_minmax(0,1fr)] md:items-start md:gap-x-10 md:gap-y-8 xl:grid-cols-[clamp(220px,21vw,300px)_minmax(0,1fr)_20rem]"
      >
        <div
          class="aspect-2/3 w-full shrink-0 overflow-hidden rounded-[10px] shadow-[0_20px_50px_rgba(0,0,0,0.45)] md:rounded-xl"
        >
          <WorkPoster
            :src="work.poster"
            :alt="work.title"
            width="300"
            height="450"
            class="h-full w-full object-cover"
          />
        </div>

        <div class="flex min-w-0 flex-col gap-5 max-md:contents md:col-start-2 md:row-start-1">
          <div class="min-w-0">
            <div class="flex flex-wrap items-center gap-1.5 md:gap-2">
              <UBadge
                v-if="work.work_type"
                :color="workTypeColor(work.work_type)"
                :ui="{ base: 'rounded-lg! h-7 px-3! text-sm! font-medium!' }"
              >
                {{ workTypeLabels[work.work_type] }}
              </UBadge>
              <UBadge v-if="workStatus" color="neutral" :ui="secondaryBadgeUi">
                {{ workStatus }}
              </UBadge>
              <UBadge v-if="runtimeLabel" color="neutral" :ui="secondaryBadgeUi">
                {{ runtimeLabel }}
              </UBadge>
            </div>

            <h1 class="heading-2 mt-2.5 font-bold text-pretty md:mt-3.5">
              {{ work.title }}
            </h1>
            <p
              v-if="work.alternative_titles?.length"
              class="mt-1.5 text-sm leading-snug text-gray-300 md:mt-2"
            >
              <span class="sr-only">Titres alternatifs : </span>
              {{ work.alternative_titles.join(' · ') }}
            </p>
          </div>

          <Rating
            :work="work"
            class="max-md:order-4 max-md:col-span-2"
            @rating-changed="emit('rating-changed')"
          />

          <dl
            v-if="facts.length"
            class="grid grid-cols-2 gap-x-4 gap-y-3.5 max-md:order-5 max-md:col-span-2 md:flex md:flex-wrap md:gap-x-8 md:gap-y-3"
          >
            <div v-for="fact in facts" :key="fact.label" class="min-w-0">
              <dt class="text-sm text-gray-300">{{ fact.label }}</dt>
              <dd class="mt-0.5 font-medium">
                <NuxtTime
                  v-if="fact.date"
                  :datetime="fact.date"
                  locale="fr-FR"
                  year="numeric"
                  month="short"
                  day="numeric"
                />
                <template v-else>{{ fact.value }}</template>
                <UnitCountDate v-if="fact.countDate" :date="fact.countDate" class="ms-1" />
              </dd>
            </div>
          </dl>

          <WorkTags :work="work" class="max-md:order-6 max-md:col-span-2 md:mt-1" />
        </div>

        <div
          class="flex min-w-0 flex-col gap-8 max-md:order-3 max-md:col-span-2 md:col-span-2 xl:col-span-1 xl:col-start-3 xl:row-start-1"
        >
          <WorkTrackingPanel
            :work="work"
            @progress-changed="(updated) => emit('progress-changed', updated)"
          />
        </div>
      </div>
    </div>
  </section>
</template>

<style scoped>
.hero {
  position: relative;
  background: var(--color-surface);
}

.hero-banner {
  position: absolute;
  inset: 0 0 auto;
  height: 320px;
  margin-top: 4rem;
  overflow: hidden;

  &::after {
    content: '';
    position: absolute;
    inset: 0;
    pointer-events: none;
    background: linear-gradient(
      to bottom,
      color-mix(in srgb, var(--color-surface) 70%, transparent) 0%,
      color-mix(in srgb, var(--color-surface) 85%, transparent) 30%,
      var(--color-surface) 100%
    );
  }

  @media (width >= 768px) {
    height: 590px;
  }
}
</style>
