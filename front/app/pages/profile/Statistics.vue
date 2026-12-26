<script setup lang="ts">
import { ROUTES } from '~/constants/routeNames';
import {
  progressUnitByWorkType,
  progressUnitLabels,
  workTypeLabelPlurals,
  workTypeLabels,
  workTypes,
  type WatchGroupStats,
  type WatchStats,
  type WatchTypeStats,
  type WorkType
} from '~/types/work';
import EstimateMark from './-components/EstimateMark.vue';
import StatsBreakdown, { type BreakdownItem } from './-components/StatsBreakdown.vue';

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

const breakdownItem = (key: string, label: string, group: WatchGroupStats): BreakdownItem => ({
  key,
  label,
  minutes: group.minutes,
  rewatchMinutes: group.rewatch_minutes,
  estimated: group.estimated_minutes > 0
});

const languageItems = (typeStats: WatchTypeStats) =>
  typeStats.languages.map((group) =>
    breakdownItem(
      group.language ?? 'unknown',
      (group.language && getLanguageName(group.language)) || group.language || 'Inconnue',
      group
    )
  );

const genreItems = (typeStats: WatchTypeStats) =>
  typeStats.genres.map((group) => breakdownItem(group.slug, group.name, group));

const rewatchLabelOf = (workType: WorkType) =>
  READING_TYPES.includes(workType) ? 'de relecture' : 'de revisionnage';

const pluralize = (count: number, { singular, plural }: UnitLabels) =>
  `${formatExactCount(count)} ${count > 1 ? plural : singular}`;

const totalMinutes = computed(() => stats.value?.total_minutes ?? 0);

const rows = computed(() =>
  WORK_TYPES.map((workType) => {
    const typeStats = stats.value!.by_type[workType];
    return {
      workType,
      ...typeStats,
      share: totalMinutes.value ? (typeStats.minutes / totalMinutes.value) * 100 : 0,
      languageItems: languageItems(typeStats),
      genreItems: genreItems(typeStats)
    };
  }).filter((row) => row.works_count > 0)
);

const summaryOf = (workTypes: WorkType[]) => {
  const typeRows = rows.value.filter((row) => workTypes.includes(row.workType));
  return {
    minutes: typeRows.reduce((sum, row) => sum + row.minutes, 0),
    rewatchMinutes: typeRows.reduce((sum, row) => sum + row.rewatch_minutes, 0),
    estimated: typeRows.some((row) => row.estimated_minutes > 0)
  };
};

const summaries = computed(() => [
  {
    label: 'Temps de visionnage',
    hint: 'Films, séries et animés',
    rewatchLabel: 'de revisionnage',
    icon: 'lucide:clapperboard',
    ...summaryOf(WORK_TYPES.filter((workType) => !READING_TYPES.includes(workType)))
  },
  {
    label: 'Temps de lecture',
    hint: 'Mangas et manhwas',
    rewatchLabel: 'de relecture',
    icon: 'lucide:book-open',
    ...summaryOf(READING_TYPES)
  }
]);

// "de revisionnage", "de relecture" or "de revisionnage et de relecture", depending on what was rewatched
const totalRewatchLabel = computed(() =>
  summaries.value
    .filter((summary) => summary.rewatchMinutes > 0)
    .map((summary) => summary.rewatchLabel)
    .join(' et ')
);

// Works in the "Vu" list whose time is not (fully) counted, for the user to fill in their progression
const worksToComplete = computed(() =>
  rows.value.flatMap((row) =>
    row.uncounted_works.map((work) => ({ ...work, workType: row.workType }))
  )
);

const TO_COMPLETE_ANCHOR = 'a-completer';

// Only the standard runtimes actually used are listed
const estimatedTypes = computed(() =>
  rows.value.filter((row) => row.estimated_minutes > 0).map((row) => row.workType)
);

const collapsedTypes = ref(new Set<WorkType>());

const isCollapsed = (workType: WorkType) => collapsedTypes.value.has(workType);

const toggleCollapsed = (workType: WorkType) => {
  const collapsed = new Set(collapsedTypes.value);
  if (!collapsed.delete(workType)) collapsed.add(workType);
  collapsedTypes.value = collapsed;
};

const hasGenreItems = computed(() => rows.value.some((row) => row.genreItems.length));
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
          <p
            v-if="stats.rewatch_minutes > 0"
            class="mt-1 flex items-center gap-1 text-sm text-gray-400"
          >
            <UIcon name="lucide:repeat" class="shrink-0" aria-hidden="true" />
            dont {{ formatDuration(stats.rewatch_minutes) }} {{ totalRewatchLabel }}
          </p>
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
          <p
            v-if="summary.rewatchMinutes > 0"
            class="mt-1 flex items-center gap-1 text-sm text-gray-400"
          >
            <UIcon name="lucide:repeat" class="shrink-0" aria-hidden="true" />
            dont {{ formatDuration(summary.rewatchMinutes) }} {{ summary.rewatchLabel }}
          </p>
        </div>
      </div>

      <UAlert
        v-if="worksToComplete.length"
        class="mt-6"
        color="warning"
        variant="subtle"
        icon="lucide:circle-alert"
        :title="`${pluralize(worksToComplete.length, { singular: 'contenu', plural: 'contenus' })} à compléter`"
      >
        <template #description>
          <p>
            {{
              worksToComplete.length > 1
                ? 'Ces œuvres de votre liste « Vu » ont un nombre'
                : 'Cette œuvre de votre liste « Vu » a un nombre'
            }}
            d'épisodes ou de chapitres inconnu : leur temps n'est pas compté tant que vous ne
            renseignez pas votre progression.
          </p>
          <UButton
            class="mt-2 px-0"
            size="sm"
            variant="link"
            color="warning"
            :to="`#${TO_COMPLETE_ANCHOR}`"
            trailing-icon="lucide:arrow-down"
          >
            Voir la liste
          </UButton>
        </template>
      </UAlert>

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

      <div class="mt-3 mb-6 flex flex-col gap-2 text-sm text-gray-400">
        <p>
          Les œuvres de votre liste « Vu » sont comptées en entier, les autres selon votre
          progression. Les revisionnages et relectures sont comptés selon le nombre de visionnages
          ou de lectures indiqué sur chaque œuvre de votre liste « Vu ».
        </p>
        <p v-if="hasGenreItems">Une œuvre est comptée dans chacun de ses genres.</p>
      </div>

      <ul class="flex flex-col gap-5">
        <li
          v-for="row in rows"
          :key="row.workType"
          class="bg-surface-light border-border rounded-xl border p-5"
        >
          <button
            type="button"
            class="flex w-full cursor-pointer flex-wrap items-baseline justify-between gap-2 text-left"
            :aria-expanded="!isCollapsed(row.workType)"
            :aria-controls="`stats-${row.workType}`"
            @click="toggleCollapsed(row.workType)"
          >
            <span class="flex items-center gap-2 font-bold">
              <UIcon
                name="lucide:chevron-down"
                class="shrink-0 self-center transition-transform"
                :class="{ '-rotate-90': isCollapsed(row.workType) }"
                aria-hidden="true"
              />
              {{ workTypeLabelPlurals[row.workType] }}
            </span>
            <span class="font-bold">
              <EstimateMark v-if="row.estimated_minutes > 0" />
              {{ formatDuration(row.minutes) }}
            </span>
          </button>

          <div class="bg-surface-elevated mt-3 h-2 overflow-hidden rounded-full">
            <div
              class="h-full rounded-full"
              :class="barClasses[row.workType]"
              :style="{ width: `${row.share}%` }"
            />
          </div>

          <div v-show="!isCollapsed(row.workType)" :id="`stats-${row.workType}`">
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
              v-if="row.rewatch_minutes > 0"
              class="mt-2 flex items-center gap-2 text-sm text-gray-300"
            >
              <UIcon name="lucide:repeat" class="shrink-0" aria-hidden="true" />
              dont {{ formatDuration(row.rewatch_minutes) }} {{ rewatchLabelOf(row.workType) }}
            </p>

            <p
              v-if="row.uncounted_works.length > 0"
              class="mt-2 flex items-center gap-2 text-sm text-gray-400"
            >
              <UIcon name="lucide:circle-alert" class="shrink-0" aria-hidden="true" />
              <NuxtLink :to="`#${TO_COMPLETE_ANCHOR}`" class="underline">
                {{ pluralize(row.uncounted_works.length, { singular: 'œuvre', plural: 'œuvres' }) }}
                à compléter
              </NuxtLink>
            </p>

            <div
              v-if="row.languageItems.length || row.genreItems.length"
              class="border-border mt-4 grid grid-cols-1 gap-6 border-t pt-4 sm:grid-cols-2"
            >
              <StatsBreakdown
                v-if="row.languageItems.length"
                title="Par langue d'origine"
                :items="row.languageItems"
                :total-minutes="row.minutes"
                :bar-class="barClasses[row.workType]"
                :rewatch-label="rewatchLabelOf(row.workType)"
              />
              <StatsBreakdown
                v-if="row.genreItems.length"
                title="Par genre"
                :items="row.genreItems"
                :total-minutes="row.minutes"
                :bar-class="barClasses[row.workType]"
                :rewatch-label="rewatchLabelOf(row.workType)"
              />
            </div>
          </div>
        </li>
      </ul>

      <template v-if="worksToComplete.length">
        <h3 :id="TO_COMPLETE_ANCHOR" class="title-sm mt-10 mb-4 scroll-mt-24 font-bold">
          Contenus à compléter
        </h3>

        <ul class="flex flex-col gap-3">
          <li v-for="work in worksToComplete" :key="work.id">
            <NuxtLink
              :to="`${ROUTES.catalogue}/${work.slug}`"
              class="bg-surface-light border-border hover:border-primary flex items-center gap-4 rounded-xl border p-3 transition-colors"
            >
              <img
                v-if="work.poster"
                :src="work.poster"
                alt=""
                class="h-16 w-11 shrink-0 rounded object-cover"
                loading="lazy"
              />
              <div
                v-else
                class="bg-surface-elevated flex h-16 w-11 shrink-0 items-center justify-center rounded"
              >
                <UIcon name="lucide:image-off" class="text-gray-400" aria-hidden="true" />
              </div>
              <div class="min-w-0 flex-1">
                <p class="truncate font-bold">{{ work.title }}</p>
                <p class="text-sm text-gray-400">{{ workTypeLabels[work.workType] }}</p>
              </div>
              <span class="flex shrink-0 items-center gap-1 text-sm text-gray-300">
                <span class="max-sm:sr-only">Renseigner ma progression</span>
                <UIcon name="lucide:chevron-right" aria-hidden="true" />
              </span>
            </NuxtLink>
          </li>
        </ul>
      </template>
    </template>
  </div>
</template>
