<script setup lang="ts">
import { ROUTES } from '~/constants/routeNames';

const { currentUser } = storeToRefs(useAuthStore());

// Sample data of the previews: they illustrate the features, they are not read from the API
const notifications = [
  {
    icon: 'lucide:tv',
    title: 'Nouvelle saison',
    detail: 'Horizon Nord · Saison 3'
  },
  { icon: 'lucide:clapperboard', title: 'Sortie', detail: '« Le Dernier Phare » est sorti' }
];

const typeStats = [
  { label: 'Séries', hours: 68 },
  { label: 'Animés', hours: 41 },
  { label: 'Films', hours: 22 },
  { label: 'Mangas', hours: 11 }
];
const maxHours = Math.max(...typeStats.map((stat) => stat.hours));
const totalHours = typeStats.reduce((total, stat) => total + stat.hours, 0);

const statisticsLink = computed(() =>
  currentUser.value ? ROUTES.profileStatistics : ROUTES.register
);
</script>

<template>
  <section class="app-container mb-24" aria-labelledby="home-highlights-title">
    <p class="text-secondary text-balance-center mb-3 text-sm font-bold uppercase">Nouveautés</p>
    <h2 id="home-highlights-title" class="heading-2 text-balance-center mb-12 font-bold">
      Ne ratez rien, mesurez tout
    </h2>

    <div class="grid grid-cols-1 gap-6 lg:grid-cols-2 lg:gap-8">
      <article
        class="border-border bg-surface-elevated flex flex-col gap-6 rounded-2xl border p-6 sm:p-8"
        aria-labelledby="home-alerts-title"
      >
        <div class="flex flex-col gap-3">
          <span
            class="bg-primary/10 text-primary flex size-10 items-center justify-center rounded-full"
          >
            <UIcon name="lucide:bell-ring" class="size-5" aria-hidden="true" />
          </span>
          <h3 id="home-alerts-title" class="heading-4 font-bold">Alertes et notifications</h3>
          <p class="text-sm text-pretty text-gray-300">
            Les sorties des œuvres de vos listes, nouvelles saisons comprises, arrivent dans vos
            notifications. Pour une œuvre à venir, activez l’alerte de sortie : un email vous
            prévient dès qu’elle est disponible.
          </p>
        </div>

        <figure class="bg-surface-light border-border flex flex-col gap-3 rounded-xl border p-4">
          <figcaption class="flex items-center gap-1.5 text-xs text-gray-300">
            <UIcon name="lucide:bell" class="size-3.5" aria-hidden="true" />
            Exemple de notifications
          </figcaption>
          <ul class="flex flex-col gap-2">
            <li
              v-for="notification in notifications"
              :key="notification.detail"
              class="flex items-center gap-3 rounded-lg bg-gray-100/5 p-3 text-sm"
            >
              <span
                class="bg-secondary/15 text-secondary flex size-8 shrink-0 items-center justify-center rounded-full"
              >
                <UIcon :name="notification.icon" class="size-4" aria-hidden="true" />
              </span>
              <div class="min-w-0">
                <p class="font-semibold">{{ notification.title }}</p>
                <p class="truncate text-gray-300">{{ notification.detail }}</p>
              </div>
            </li>
          </ul>
          <p
            class="bg-primary/15 text-primary flex w-fit items-center gap-1.5 rounded-full px-3 py-1.5 text-sm font-semibold"
          >
            <UIcon name="lucide:bell-ring" class="size-3.5" aria-hidden="true" />
            Alerte de sortie activée
          </p>
        </figure>

        <UButton
          :to="{ path: ROUTES.catalogue, query: { status: 'upcoming' } }"
          variant="ghost"
          trailing-icon="lucide:arrow-right"
          class="mt-auto w-fit"
        >
          Voir les œuvres à venir
        </UButton>
      </article>

      <article
        class="border-border bg-surface-elevated flex flex-col gap-6 rounded-2xl border p-6 sm:p-8"
        aria-labelledby="home-statistics-title"
      >
        <div class="flex flex-col gap-3">
          <span
            class="bg-primary/10 text-primary flex size-10 items-center justify-center rounded-full"
          >
            <UIcon name="lucide:chart-pie" class="size-5" aria-hidden="true" />
          </span>
          <h3 id="home-statistics-title" class="heading-4 font-bold">Vos statistiques</h3>
          <p class="text-sm text-pretty text-gray-300">
            Temps passé à regarder et à lire, revisionnages compris : retrouvez le détail par
            format, par genre et par langue d’origine dans votre profil.
          </p>
        </div>

        <figure class="bg-surface-light border-border flex flex-col gap-4 rounded-xl border p-4">
          <figcaption class="flex items-center justify-between gap-2 text-xs text-gray-300">
            <span class="flex items-center gap-1.5">
              <UIcon name="lucide:chart-pie" class="size-3.5" aria-hidden="true" />
              Exemple de statistiques
            </span>
            <span class="text-base font-bold text-gray-100">{{ totalHours }} h</span>
          </figcaption>
          <ul class="flex flex-col gap-3">
            <li v-for="stat in typeStats" :key="stat.label" class="flex flex-col gap-1.5 text-sm">
              <div class="flex items-center justify-between">
                <span class="text-gray-300">{{ stat.label }}</span>
                <span class="font-semibold">{{ stat.hours }} h</span>
              </div>
              <div class="h-2 overflow-hidden rounded-full bg-gray-100/10" aria-hidden="true">
                <div
                  class="from-primary to-secondary h-full rounded-full bg-linear-to-r"
                  :style="{ width: `${(stat.hours / maxHours) * 100}%` }"
                />
              </div>
            </li>
          </ul>
        </figure>

        <UButton
          :to="statisticsLink"
          variant="ghost"
          trailing-icon="lucide:arrow-right"
          class="mt-auto w-fit"
        >
          {{ currentUser ? 'Voir mes statistiques' : 'Créer mon compte pour les voir' }}
        </UButton>
      </article>
    </div>
  </section>
</template>
