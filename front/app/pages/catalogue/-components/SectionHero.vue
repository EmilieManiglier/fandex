<script setup lang="ts">
import { toast } from '@yusufceng1z/ding-vue';
import type { BreadcrumbItem } from '@nuxt/ui';
import { ROUTES } from '~/constants/routeNames.ts';
import { workTypeLabelPlurals, workTypeLabels, type Work } from '~/types/work';

import Rating from './Rating.vue';
import Progress from './Progress.vue';
import SeasonsProgress from './SeasonsProgress.vue';
import AddToListModal from './AddToListModal.vue';

const props = defineProps<{ work: Work }>();

const emit = defineEmits<{
  (e: 'rating-changed'): void;
}>();

const authStore = useAuthStore();
const { currentUser } = storeToRefs(authStore);
const isAdmin = computed(() => currentUser.value?.admin ?? false);

const { isInFavorites, toggleFavorite } = useFavorites();

const isFavoriteLoading = ref(false);
const isFavorite = computed(() => isInFavorites(props.work.slug));
const showListModal = ref(false);

// A season page also lists its sibling seasons: only a main work is tracked season by season
const isTrackedBySeasons = computed(() => !props.work.parent_work && props.work.seasons?.length > 0);

const workStatus = computed(() => {
  if (!props.work?.status) return '';

  if (props.work.status === 'finished') return 'Terminé';
  if (props.work.status === 'ongoing') return 'En cours';
  if (props.work.status === 'cancelled') return 'Annulé';
  if (props.work.status === 'upcoming') return 'À venir';

  return '';
});

const breadcrumbs = computed<BreadcrumbItem[]>(() => {
  const label = workTypeLabelPlurals[props.work.work_type];

  return [
    { label: 'Accueil', to: ROUTES.home },
    { label: 'Catalogue', to: ROUTES.catalogue },
    ...(label
      ? [
          {
            label,
            to: `${ROUTES.catalogue}?work_type=${props.work.work_type}`
          }
        ]
      : []),
    { label: props.work.title }
  ];
});

function openListModal() {
  if (!currentUser.value) return;

  showListModal.value = true;
}

async function handleFavoriteClick() {
  if (!currentUser.value || !props.work) return;

  isFavoriteLoading.value = true;

  const success = await toggleFavorite(props.work.slug);
  if (success) {
    toast.success('Favoris mis à jour', {
      description: `${props.work.title} a été ${isFavorite.value ? 'ajouté à' : 'retiré de'} vos favoris.`,
      image: props.work.poster ?? undefined
    });
  }
  isFavoriteLoading.value = false;
}
</script>

<template>
  <section class="hero">
    <UBreadcrumb
      :items="breadcrumbs"
      class="catalogue-breadcrumb absolute top-30 left-4 z-20 lg:left-6"
      separator-icon="stash:chevron-right-duotone"
    />

    <div
      v-if="!work.banner"
      class="hero-banner bg-brand-gradient"
    />
    <div
      v-else
      class="hero-banner"
      :style="{ background: `url(${work.banner}) no-repeat center 42% / cover` }"
    />

    <div
      class="app-container relative z-1 flex flex-col items-start gap-8 pt-72 md:min-h-155 md:flex-row"
    >
      <div
        class="border-border h-50 w-35 shrink-0 overflow-hidden rounded-2xl border md:h-64 md:w-48 lg:h-80 lg:w-52"
      >
        <NuxtImg
          v-if="work.poster"
          :src="work.poster"
          :alt="work.title"
          class="h-full w-full object-cover"
        />
        <div
          v-else
          class="font-title bg-surface-elevated flex h-full w-full flex-col items-center justify-center gap-4 text-xl text-gray-300"
        >
          <UIcon name="streamline-freehand:movies-reel-rating" />
          Fandex
        </div>
      </div>

      <div class="flex min-w-0 flex-1 flex-col items-start gap-4">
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

        <div class="flex flex-col gap-6 md:flex-row">
          <Rating :work="work" @rating-changed="emit('rating-changed')" />
        </div>

        <div class="flex flex-col gap-6 md:flex-row md:flex-wrap md:gap-y-4">
          <div
            v-if="work.episode_count"
            class="flex flex-col gap-1 whitespace-nowrap xl:w-44 xl:shrink-0"
          >
            <span class="text-xs font-bold tracking-wider text-gray-300 uppercase">
              Nombre d'épisodes
            </span>
            <span class="text-sm">{{ work.episode_count ?? 'N/A' }}</span>
          </div>

          <div
            v-if="work.chapter_count"
            class="flex flex-col gap-1 whitespace-nowrap xl:w-44 xl:shrink-0"
          >
            <span class="text-xs font-bold tracking-wider text-gray-300 uppercase">
              Nombre de chapitres
            </span>
            <span class="text-sm">{{ work.chapter_count ?? 'N/A' }}</span>
          </div>

          <div
            v-if="work.release_date || work.release_year"
            class="flex flex-col gap-1 whitespace-nowrap xl:w-44 xl:shrink-0"
            :class="{
              'md:border-l md:border-gray-300 md:pl-4': work.episode_count || work.chapter_count
            }"
          >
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
            <span v-else class="text-sm">{{ work.release_year ?? 'N/A' }}</span>
          </div>

          <div
            class="flex flex-col gap-1 whitespace-nowrap xl:w-44 xl:shrink-0"
            :class="{
              'md:border-l md:border-gray-300 md:pl-4':
                work.episode_count || work.chapter_count || work.release_date || work.release_year
            }"
          >
            <span class="text-xs font-bold tracking-wider text-gray-300 uppercase">
              Langue d'origine
            </span>
            <span class="text-sm capitalize">
              {{ getLanguageName(work.original_language ?? '') }}
            </span>
          </div>

          <div
            v-if="work.genres && work.genres.length"
            class="md:border-gray-300 flex flex-col gap-1 whitespace-nowrap md:border-l md:pl-4 xl:min-w-44"
          >
            <span class="text-xs font-bold text-gray-300 uppercase">Genres</span>
            <div class="flex flex-wrap gap-2">
              <UBadge v-for="genre in work.genres" :key="genre.slug" color="neutral">
                {{ genre.name }}
              </UBadge>
            </div>
          </div>
        </div>

        <SeasonsProgress v-if="isTrackedBySeasons" :work="work" />
        <Progress v-else :work="work" />

        <div class="mt-6 flex w-full flex-col gap-2 md:gap-4 lg:flex-row">
          <UTooltip
            text="Connectez-vous pour ajouter ce contenu dans vos favoris"
            :delay-duration="0"
            :content="{
              align: 'center',
              side: 'top',
              sideOffset: 8
            }"
            :disabled="!!currentUser"
          >
            <UButton
              class="max-lg:w-full"
              :icon="isFavorite ? 'ic:round-favorite' : 'lucide:heart'"
              @click="handleFavoriteClick"
            >
              {{ isFavorite ? 'Dans vos favoris' : 'Ajouter aux favoris' }}
            </UButton>
          </UTooltip>

          <UTooltip
            text="Connectez-vous pour ajouter ce contenu dans une de vos listes"
            :delay-duration="0"
            :content="{
              align: 'center',
              side: 'top',
              sideOffset: 8
            }"
            :disabled="!!currentUser"
          >
            <UButton
              color="neutral"
              class="max-lg:w-full"
              icon="lucide:bookmark-plus"
              @click="openListModal"
            >
              Ajouter à une liste
            </UButton>
          </UTooltip>

          <AddToListModal v-if="currentUser" v-model:open="showListModal" :work="work" />

          <UButton
            v-if="isAdmin"
            :to="`${ROUTES.adminWorks}/${work.slug}`"
            color="neutral"
            icon="lucide:clipboard-pen-line"
            class="max-lg:w-full"
          >
            Administrer
          </UButton>
        </div>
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
    margin-top: 5.5rem;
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
