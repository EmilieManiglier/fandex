<script setup lang="ts">
import { ROUTES } from '~/constants/routeNames';
import { workTypeLabelPlurals, workTypes, type WorkStats, type WorkType } from '~/types/work';

const { data: workStatsData } = await useApiFetch<WorkStats>('/works/stats');

const totalWorks = computed(() => workStatsData.value?.total ?? 0);

const stats = computed(() => [
  {
    label: "Nombre total d'œuvres",
    value: formatNumber(totalWorks.value),
    icon: 'lucide:chart-column-big'
  },
  {
    label: 'Nombre de films',
    value: formatNumber(workCount(workTypes.MOVIE)),
    icon: 'lucide:clapperboard',
    color: workTypeClasses(workTypes.MOVIE)
  },
  {
    label: 'Nombre de séries',
    value: formatNumber(workCount(workTypes.SERIE)),
    icon: 'lucide:tv',
    color: workTypeClasses(workTypes.SERIE)
  },
  {
    label: "Nombre d'animés",
    value: formatNumber(workCount(workTypes.ANIME)),
    icon: 'lucide:sparkles',
    color: workTypeClasses(workTypes.ANIME)
  },
  {
    label: 'Nombre de mangas',
    value: formatNumber(workCount(workTypes.MANGA)),
    icon: 'lucide:book-open',
    color: workTypeClasses(workTypes.MANGA)
  }
]);

const contentBreakdown = computed(() =>
  [
    { workType: workTypes.MOVIE, color: 'bg-primary' },
    { workType: workTypes.SERIE, color: 'bg-secondary' },
    { workType: workTypes.ANIME, color: 'bg-warning' },
    { workType: workTypes.MANGA, color: 'bg-purple' }
  ].map(({ workType, color }) => ({
    label: workTypeLabelPlurals[workType],
    value: totalWorks.value > 0 ? Math.round((workCount(workType) / totalWorks.value) * 100) : 0,
    color
  }))
);

// TODO: Fetch recent activities from the API instead of using hardcoded data.
const recentActivities = [
  { title: 'Nouveau ajouté: Neon Circuit', time: 'Il y a 12 min', color: 'bg-violet-500' },
  { title: 'Franchise modifiée: Marvel', time: 'Il y a 48 min', color: 'bg-emerald-500' },
  { title: 'Utilisateur inscrit: alex@email.com', time: 'Il y a 1 h', color: 'bg-cyan-500' }
];

function formatNumber(value: number): string {
  return new Intl.NumberFormat('fr-FR').format(value).replace(/[\u00A0\u202F]/g, ' ');
}

function workCount(workType: WorkType): number {
  return workStatsData.value?.by_type[workType] ?? 0;
}
</script>

<template>
  <div class="app-container mt-22 min-h-screen">
    <div class="mb-12">
      <p class="subtext">Espace d'administration</p>
      <h1 class="heading-2 mt-3 font-bold text-gray-100">Tableau de bord</h1>
    </div>

    <section class="grid grid-cols-2 gap-4 xl:grid-cols-4">
      <article
        v-for="(stat, index) in stats"
        :key="stat.label"
        class="border-border bg-surface-dark relative overflow-hidden rounded-2xl border p-4"
        :class="index === 0 ? 'col-span-2 xl:col-span-4' : ''"
      >
        <div
          v-if="stat.icon"
          class="flex h-9 w-9 items-center justify-center rounded-full border text-gray-100"
          :class="[stat.color ?? 'border-border bg-white/5']"
        >
          <UIcon :name="stat.icon" />
        </div>
        <div class="relative mt-8 text-4xl font-bold tracking-wide text-white">
          {{ stat.value }}
        </div>
        <div class="relative mt-1 text-sm text-gray-300">{{ stat.label }}</div>
      </article>
    </section>

    <div class="bg-surface-dark border-border mt-6 rounded-2xl border p-3">
      <div class="mb-2 flex items-center justify-between text-xs text-gray-300">
        <span>Répartition du contenu</span>
        <span class="text-gray-400">{{ formatNumber(totalWorks) }} œuvres</span>
      </div>
      <div class="space-y-2.5">
        <div
          v-for="item in contentBreakdown"
          :key="item.label"
          class="flex items-center gap-3 text-[11px] text-gray-300"
        >
          <span class="w-12">{{ item.label }}</span>
          <div class="h-2 flex-1 overflow-hidden rounded-full bg-white/5">
            <div
              :class="`${item.color} h-full rounded-full`"
              :style="{ width: `${item.value}%` }"
            />
          </div>
        </div>
      </div>
    </div>

    <section class="mt-6 grid gap-4 xl:grid-cols-[1.05fr_1.4fr]">
      <div class="bg-surface-dark rounded-2xl border border-white/8 p-4">
        <div class="mb-4 flex items-center justify-between">
          <h2 class="heading-3 font-semibold text-white">Gestion du contenu</h2>
          <span class="text-xs font-medium tracking-[0.12em] text-gray-400 uppercase">
            Actions rapides
          </span>
        </div>

        <div class="space-y-3">
          <div class="grid grid-cols-2 gap-3">
            <div class="border-primary/40 bg-primary/10 rounded-2xl border p-3">
              <div class="flex items-center justify-between">
                <div
                  class="bg-primary/45 flex h-7 w-7 items-center justify-center rounded-lg text-gray-200"
                >
                  <UIcon name="ion:library" />
                </div>

                <span class="text-xl font-bold text-white">{{ formatNumber(totalWorks) }}</span>
              </div>

              <div class="mt-4 text-sm text-gray-300">Gérer les œuvres</div>
              <UButton
                trailing-icon="ic:round-arrow-right-alt"
                size="sm"
                :to="ROUTES.adminWorks"
                :ui="{ base: 'p-2! mt-4' }"
              >
                Accéder
              </UButton>
            </div>

            <div class="border-secondary/40 bg-secondary/10 rounded-2xl border p-3">
              <div class="flex items-center justify-between">
                <div
                  class="bg-secondary/15 flex h-7 w-7 items-center justify-center rounded-full text-gray-200"
                >
                  <UIcon name="ic:round-library-books" />
                </div>

                <span class="text-xl font-bold text-white">642</span>
              </div>
              <div class="mt-4 text-sm text-gray-300">Gérer les franchises</div>
              <UButton
                color="secondary"
                trailing-icon="ic:round-arrow-right-alt"
                size="sm"
                :to="ROUTES.adminFranchises"
                :ui="{ base: 'p-2! mt-4' }"
              >
                Accéder
              </UButton>
            </div>
          </div>
        </div>
      </div>

      <div class="bg-surface-dark rounded-2xl border border-white/8 p-4">
        <div class="mb-4 flex items-center justify-between">
          <h2 class="text-lg font-semibold text-white">Activité récente</h2>
          <button class="text-[11px] font-medium tracking-[0.12em] text-gray-400 uppercase">
            Voir tout
          </button>
        </div>

        <div class="space-y-3">
          <div
            v-for="activity in recentActivities"
            :key="activity.title"
            class="bg-surface-elevated flex items-center gap-3 rounded-xl border border-white/6 px-3 py-2.5"
          >
            <span class="h-2.5 w-2.5 shrink-0 rounded-full" :class="activity.color" />
            <div class="min-w-0 flex-1">
              <div class="truncate text-sm text-white">{{ activity.title }}</div>
            </div>
            <div class="shrink-0 text-xs text-gray-400">{{ activity.time }}</div>
          </div>
        </div>
      </div>
    </section>
  </div>
</template>
