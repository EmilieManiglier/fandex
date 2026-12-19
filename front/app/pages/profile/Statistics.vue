<script setup lang="ts">
import { ROUTES } from '~/constants/routeNames';
import {
  progressUnitByWorkType,
  progressUnitLabels,
  workTypeLabelPlurals,
  workTypes,
  type WatchStats,
  type WorkType
} from '~/types/work';
import EstimateMark from './-components/EstimateMark.vue';

definePageMeta({ path: '/profil/mes-statistiques', layout: 'profile-layout' });

const { data: stats, error } = await useApiFetch<WatchStats>('/watch_stats');

const WORK_TYPES = Object.values(workTypes);
// Mangas and manhwas are read: no source gives their reading time, it is always estimated
const READING_TYPES: WorkType[] = [workTypes.MANGA, workTypes.MANHWA];

type UnitLabels = { singular: string; plural: string };

// Movies have no progression unit: each one counts as a unit
const MOVIE_UNIT_LABELS: UnitLabels = { singular: 'film', plural: 'films' };

const unitLabelsOf = (workType: WorkType): UnitLabels => {
  const unit = progressUnitByWorkType[workType];
  if (!unit) return MOVIE_UNIT_LABELS;

  const { singular, plural } = progressUnitLabels[unit];
  return { singular: singular.toLocaleLowerCase('fr-FR'), plural };
};

const standardRuntimeLabels: Record<WorkType, string> = {
  movie: 'film',
  serie: 'épisode de série',
  anime: "épisode d'animé",
  manga: 'chapitre de manga',
  manhwa: 'chapitre de manhwa'
};

const barClasses: Record<WorkType, string> = {
  movie: 'bg-primary',
  serie: 'bg-secondary',
  anime: 'bg-warning',
  manga: 'bg-purple',
  manhwa: 'bg-pink'
};

const pluralize = (count: number, { singular, plural }: UnitLabels) =>
  `${formatExactCount(count)} ${count > 1 ? plural : singular}`;

const totalMinutes = computed(() => stats.value?.total_minutes ?? 0);

const rows = computed(() =>
  WORK_TYPES.map((workType) => {
    const typeStats = stats.value!.by_type[workType];
    return {
      workType,
      ...typeStats,
      share: totalMinutes.value ? (typeStats.minutes / totalMinutes.value) * 100 : 0
    };
  }).filter((row) => row.works_count > 0)
);

const summaryOf = (workTypes: WorkType[]) => {
  const typeRows = rows.value.filter((row) => workTypes.includes(row.workType));
  return {
    minutes: typeRows.reduce((sum, row) => sum + row.minutes, 0),
    estimated: typeRows.some((row) => row.estimated_minutes > 0)
  };
};

const summaries = computed(() => [
  {
    label: 'Temps de visionnage',
    hint: 'Films, séries et animés',
    icon: 'lucide:clapperboard',
    ...summaryOf(WORK_TYPES.filter((workType) => !READING_TYPES.includes(workType)))
  },
  {
    label: 'Temps de lecture',
    hint: 'Mangas et manhwas',
    icon: 'lucide:book-open',
    ...summaryOf(READING_TYPES)
  }
]);

// Only the standard runtimes actually used are listed
const estimatedTypes = computed(() =>
  rows.value.filter((row) => row.estimated_minutes > 0).map((row) => row.workType)
);
</script>

<template>
  <div class="mb-24 max-lg:py-4">
    <div class="mt-10 mb-6 flex items-center justify-between gap-4 lg:mt-0">
      <h2 class="heading-3 font-bold">Mes statistiques</h2>
    </div>

    <UAlert
      v-if="error"
      color="error"
      variant="subtle"
      icon="lucide:circle-alert"
      title="Impossible de charger vos statistiques"
      description="Réessayez dans quelques instants."
    />

    <div
      v-else-if="!stats || rows.length === 0"
      class="border-border rounded-xl border border-dashed p-5 text-sm text-gray-300"
    >
      <p>
        Ajoutez des œuvres à votre liste « Vu » ou suivez votre progression pour voir le temps passé
        devant vos films, séries, animés et dans vos mangas.
      </p>
      <UButton class="mt-4" :to="ROUTES.catalogue" trailing-icon="lucide:arrow-right">
        Voir le catalogue
      </UButton>
    </div>

    <template v-else>
      <div class="grid grid-cols-1 gap-4 sm:grid-cols-3">
        <div class="bg-surface-light border-border rounded-xl border p-5">
          <p class="flex items-center gap-2 text-sm text-gray-300">
            <UIcon name="lucide:clock" aria-hidden="true" />
            Temps total
          </p>
          <p class="mt-3 text-2xl font-bold">
            <EstimateMark v-if="stats.estimated_minutes > 0" />
            {{ formatDuration(totalMinutes) }}
          </p>
          <p class="mt-1 text-sm text-gray-400">soit {{ formatHours(totalMinutes) }}</p>
        </div>

        <div
          v-for="summary in summaries"
          :key="summary.label"
          class="bg-surface-light border-border rounded-xl border p-5"
        >
          <p class="flex items-center gap-2 text-sm text-gray-300">
            <UIcon :name="summary.icon" aria-hidden="true" />
            {{ summary.label }}
          </p>
          <p class="mt-3 text-2xl font-bold">
            <EstimateMark v-if="summary.estimated" />
            {{ formatDuration(summary.minutes) }}
          </p>
          <p class="mt-1 text-sm text-gray-400">{{ summary.hint }}</p>
        </div>
      </div>

      <UAlert
        v-if="estimatedTypes.length"
        class="mt-6"
        color="info"
        variant="subtle"
        icon="lucide:info"
        title="Certaines durées sont estimées"
      >
        <template #description>
          <p>
            Les temps précédés de « ≈ » comprennent une estimation. Quand la durée des épisodes
            d'une saison n'est pas connue, celle de la série est utilisée. À défaut, ou quand la
            durée d'un film n'est pas connue, une durée standard est utilisée. Les mangas et manhwas
            n'ayant pas de durée connue, leur temps de lecture est toujours estimé.
          </p>
          <p class="mt-2">Durées standard :</p>
          <ul class="mt-1 flex flex-col gap-1">
            <li v-for="workType in estimatedTypes" :key="workType">
              {{ standardRuntimeLabels[workType] }} :
              {{ formatDuration(stats.default_runtimes[workType]) }}
            </li>
          </ul>
        </template>
      </UAlert>

      <h3 class="title-sm mt-10 mb-4 font-bold">Par type</h3>

      <p class="mt-3 mb-6 text-sm text-gray-400">
        Les œuvres de votre liste « Vu » sont comptées en entier, les autres selon votre
        progression. Les revisionnages ne sont pas comptés.
      </p>

      <ul class="flex flex-col gap-5">
        <li
          v-for="row in rows"
          :key="row.workType"
          class="bg-surface-light border-border rounded-xl border p-5"
        >
          <div class="flex flex-wrap items-baseline justify-between gap-2">
            <span class="font-bold">{{ workTypeLabelPlurals[row.workType] }}</span>
            <span class="font-bold">
              <EstimateMark v-if="row.estimated_minutes > 0" />
              {{ formatDuration(row.minutes) }}
            </span>
          </div>

          <div class="bg-surface-elevated mt-3 h-2 overflow-hidden rounded-full">
            <div
              class="h-full rounded-full"
              :class="barClasses[row.workType]"
              :style="{ width: `${row.share}%` }"
            />
          </div>

          <div class="mt-3 flex flex-wrap justify-between gap-2 text-sm text-gray-300">
            <span>
              {{ pluralize(row.works_count, { singular: 'œuvre', plural: 'œuvres' }) }}
              · {{ pluralize(row.units_count, unitLabelsOf(row.workType)) }}
            </span>
            <span v-if="row.estimated_minutes > 0 && row.estimated_minutes < row.minutes">
              dont {{ formatDuration(row.estimated_minutes) }} estimées
            </span>
            <span v-else-if="row.estimated_minutes > 0">Durée estimée</span>
          </div>

          <p
            v-if="row.uncounted_works_count > 0"
            class="mt-2 flex items-center gap-2 text-sm text-gray-400"
          >
            <UIcon name="lucide:circle-alert" class="shrink-0" aria-hidden="true" />
            {{ pluralize(row.uncounted_works_count, { singular: 'œuvre', plural: 'œuvres' }) }}
            dont le nombre de {{ unitLabelsOf(row.workType).plural }} est inconnu
            {{ row.uncounted_works_count > 1 ? 'ne sont' : "n'est" }} pas
            {{ row.uncounted_works_count > 1 ? 'comptées' : 'comptée' }} en entier.
          </p>
        </li>
      </ul>
    </template>
  </div>
</template>
