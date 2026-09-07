<script lang="ts" setup>
import { workTypeLabels, workTypes, type Work, type WorkType } from '~/types/work';
import { useAuthStore } from '~/stores/auth';
import AddToListModal from './-components/AddToListModal.vue';
import { ROUTES } from '~/constants/routeNames';

const props = defineProps<{ workType: WorkType }>();

const route = useRoute();
const toast = useToast();
const authStore = useAuthStore();
const { currentUser } = storeToRefs(authStore);

const isAdmin = computed(() => currentUser.value?.admin ?? false);

const slug = computed(() => route.params.slug as string);
const workStatus = computed(() => {
  if (!work.value?.status) return '';

  if (work.value.status === 'finished') return 'Terminé';
  if (work.value.status === 'ongoing') return 'En cours';
  if (work.value.status === 'cancelled') return 'Annulé';

  return '';
});

const { data: work } = await useApiFetch<Work>(`/works/${slug.value}`);
const apiFetch = useApiFetchRaw();

const { fetchFavorites, isInFavorites, toggleFavorite, isAuthenticated } = useFavorites();

const isFavorite = ref(false);
const isFavoriteLoading = ref(false);
const isRatingLoading = ref(false);

// Fetch user favorites only on client side to avoid hydration mismatch
onMounted(async () => {
  if (isAuthenticated.value && work.value) {
    await fetchFavorites();
    isFavorite.value = isInFavorites(work.value.slug);
  }
});

// Watch for authentication changes after mount
watch(isAuthenticated, async (authenticated) => {
  if (authenticated && work.value) {
    await fetchFavorites();
    isFavorite.value = isInFavorites(work.value.slug);
  } else {
    isFavorite.value = false;
  }
});

const backLink = computed(() => {
  switch (props.workType) {
    case workTypes.MOVIE:
      return '/films';
    case workTypes.SERIE:
      return '/series';
    case workTypes.ANIME:
      return '/animes';
    case workTypes.MANGA:
      return '/mangas';
    default:
      return '/recherche';
  }
});

async function handleFavoriteClick() {
  if (!isAuthenticated.value || !work.value) return;

  isFavoriteLoading.value = true;

  const success = await toggleFavorite(work.value.slug);
  if (success) {
    isFavorite.value = isInFavorites(work.value.slug);

    toast.add({
      title: 'Favoris mis à jour',
      description: `${work.value.title} a été ${isFavorite.value ? 'ajouté à' : 'retiré de'} vos favoris.`,
      icon: isFavorite.value ? 'material-symbols-light:favorite-rounded' : 'i-lucide-heart',
      color: 'success'
    });
  }
  isFavoriteLoading.value = false;
}

const favoriteIcon = computed(() =>
  isFavorite.value
    ? 'material-symbols-light:heart-check'
    : 'material-symbols-light:heart-plus-outline-rounded'
);

async function handleRatingChange(score: number) {
  if (!currentUser.value || !work.value || isRatingLoading.value) return;

  isRatingLoading.value = true;

  try {
    const updatedWork = await apiFetch<Work>(`/works/${work.value.slug}/rating`, {
      method: 'POST',
      body: { score }
    });

    work.value = updatedWork;
  } catch {
    toast.add({ title: 'Impossible d’enregistrer la note', color: 'error' });
  } finally {
    isRatingLoading.value = false;
  }
}

useSeoMeta({
  title: work.value ? `${work.value.title} - Fandex` : 'Fandex',
  description: `Découvrez ${work.value?.title} sur Fandex, la plateforme de référence pour les fans de films, séries, animes et mangas`
});
</script>

<template>
  <div v-if="!work" class="flex-center-center min-h-dvh flex-col space-y-4 p-4 text-lg">
    <div class="flex-center-center h-20 w-20 rounded-full bg-(--color-description)/10">
      <UIcon
        name="streamline-freehand:server-error-404-not-found"
        class="size-10 text-(--color-description)"
      />
    </div>
    <p>Ce contenu n'existe pas</p>

    <UButton
      :to="backLink"
      class="gap-1 rounded-full px-8 py-3.5"
      variant="outline"
      icon="material-symbols:arrow-left-alt-rounded"
    >
      Retour à la liste des <span class="lowercase">{{ workTypeLabels[workType] }}s</span>
    </UButton>
  </div>

  <div v-if="work" class="min-h-screen">
    <div class="relative h-[50vh] min-h-100 overflow-hidden">
      <NuxtImg
        v-if="work.banner || work.poster"
        :src="work.banner || work.poster || undefined"
        alt=""
        class="h-full w-full object-cover"
      />
      <div class="hero-bg" />
    </div>

    <div class="relative z-10 mx-auto -mt-48 px-4">
      <div class="flex flex-col gap-8 md:flex-row">
        <div class="shrink-0">
          <div
            class="shadow-primary/10 mb-4 aspect-2/3 w-48 overflow-hidden rounded-lg border-2 border-(--color-surface-700) shadow-2xl md:w-56"
          >
            <NuxtImg
              v-if="work.poster"
              :src="work.poster"
              :alt="work.title"
              class="h-full w-full object-cover"
            />
          </div>

          <AddToListModal :work="work" />
        </div>

        <div class="flex-1">
          <div class="mb-1 flex flex-wrap items-center gap-5">
            <button
              v-if="isAuthenticated"
              type="button"
              class="flex-center-center group h-8 w-8 shrink-0 rounded-full bg-white"
              :disabled="isFavoriteLoading"
              @click="handleFavoriteClick"
            >
              <UIcon
                v-if="isFavoriteLoading"
                name="svg-spinners:ring-resize"
                class="text-secondary h-5 w-5 transition-transform group-hover:scale-110"
              />
              <UIcon
                v-else
                :name="favoriteIcon"
                class="text-secondary h-6 w-6 transition-transform group-hover:scale-110"
              />
              <span class="sr-only">
                {{ isFavorite ? 'Retirer des favoris' : 'Ajouter aux favoris' }}
              </span>
            </button>

            <NuxtLink
              v-if="isAdmin"
              :to="`${ROUTES.adminWorks}/${work.slug}`"
              class="flex-center-center group h-8 w-8 shrink-0 rounded-full bg-white"
            >
              <UIcon
                name="material-symbols-light:edit-outline-rounded"
                class="text-secondary h-5 w-5 transition-transform group-hover:scale-110"
              />
              <span class="sr-only">Modifier</span>
            </NuxtLink>

            <h1 class="text-3xl font-bold md:text-4xl">{{ work.title }}</h1>
          </div>

          <p class="mb-4 flex flex-wrap items-center gap-1 text-xs text-white">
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

          <div class="mb-6 flex flex-wrap gap-1.5">
            <UBadge
              v-for="genre in work.genres"
              :key="genre.slug"
              color="secondary"
              class="rounded-full text-white"
            >
              {{ genre.name }}
            </UBadge>
          </div>

          <SanitizedHtml
            v-if="work.synopsis"
            :content="work.synopsis"
            class="mb-8 max-w-3xl leading-relaxed text-(--color-description)"
          />
          <p v-else class="mb-8 max-w-3xl leading-relaxed text-(--color-description)">
            Aucun synopsis disponible pour ce contenu
          </p>

          <div
            class="mb-8 grid max-w-3xl grid-cols-2 gap-4 rounded-lg border border-(--color-border) bg-(--color-surface-700) p-4 sm:grid-cols-3"
          >
            <div>
              <p class="text-xs text-(--color-description)/80">Statut</p>
              <p class="text-sm font-medium">{{ workStatus }}</p>
            </div>

            <div v-if="work.seasons?.length === 1 && work.seasons[0]?.aired_at">
              <p class="text-xs text-(--color-description)/80">Date de sortie</p>
              <NuxtTime
                v-if="work.seasons[0]?.aired_at"
                :datetime="work.seasons[0].aired_at"
                class="block text-sm font-medium"
              />
            </div>

            <div v-if="work.seasons?.length === 1 && work.seasons[0]?.episode_count">
              <p class="text-xs text-(--color-description)/80">Épisodes</p>
              <p class="text-sm font-medium">{{ work.seasons[0]?.episode_count ?? 'N/A' }}</p>
            </div>

            <div v-if="work.seasons?.length > 1">
              <p class="text-xs text-(--color-description)/80">Saisons</p>
              <p class="text-sm font-medium">{{ work.seasons.length }}</p>
            </div>
          </div>
        </div>
      </div>

      <!-- Rating section -->
      <section class="my-8 border-t border-b border-(--color-border) py-8">
        <h2 class="mb-4 text-xl font-bold">Note</h2>
        <div class="flex flex-col gap-8 sm:flex-row">
          <div class="flex items-center gap-4">
            <div class="text-primary flex items-baseline gap-1 font-bold">
              <span class="text-4xl">
                {{ work.global_rating ? Number(work.global_rating).toFixed(1) : 'N/A' }}
              </span>
              <span v-if="work.global_rating" class="text-xl">/ 10</span>
            </div>

            <div>
              <ClientOnly>
                <UInputRating
                  readonly
                  color="warning"
                  empty-icon="i-ph-star"
                  icon="i-ph-star-fill"
                  :model-value="Number(work.global_rating ?? 0)"
                  :length="10"
                  :step="0.5"
                />
              </ClientOnly>
              <p class="mt-1 text-xs">Note moyenne Fandex</p>
            </div>
          </div>

          <div class="flex items-center gap-4 md:border-l md:border-(--color-border) md:pl-8">
            <div class="text-primary flex items-baseline gap-1 font-bold">
              <span class="text-4xl">
                {{ work.user_rating ? Number(work.user_rating).toFixed(1) : 'N/A' }}
              </span>
              <span v-if="work.user_rating" class="text-xl">/ 10</span>
            </div>

            <div>
              <ClientOnly>
                <UInputRating
                  v-if="currentUser"
                  color="warning"
                  empty-icon="i-ph-star"
                  icon="i-ph-star-fill"
                  hoverable
                  :length="10"
                  :step="0.5"
                  :disabled="isRatingLoading"
                  :model-value="Number(work.user_rating ?? 0)"
                  @update:model-value="handleRatingChange"
                />
              </ClientOnly>
              <p v-if="currentUser" class="mt-1 text-xs">Ma note</p>
              <p v-else class="text-sm">Connectez-vous pour ajouter ou voir votre note</p>
            </div>
          </div>
        </div>
      </section>

      <section
        v-if="work.franchise?.works?.length"
        class="my-8 border-t border-(--color-border) pt-8"
      >
        <h2 class="mb-1 text-xl font-bold">{{ work.franchise.name }}</h2>
        <p class="mb-6 text-sm text-(--color-description)/80">Autres médias de cette franchise</p>

        <div class="grid grid-cols-2 gap-4 sm:grid-cols-3 md:grid-cols-4 lg:grid-cols-5">
          <WorkCard
            v-for="franchiseWork in work.franchise.works"
            :key="franchiseWork.slug"
            :work="franchiseWork"
          />
        </div>
      </section>

      <section v-if="work.seasons?.length > 1">
        <h2 class="mb-4 text-xl font-bold">Saisons</h2>

        <div v-for="(season, index) in work.seasons" :key="season.id" class="mb-12 flex gap-6">
          <div
            class="shadow-primary/10 aspect-2/3 w-32 shrink-0 overflow-hidden rounded-lg shadow-lg max-md:h-44"
          >
            <NuxtImg
              v-if="season.poster"
              :src="season.poster"
              :alt="season.title"
              class="h-full w-full object-cover"
            />
            <div
              v-else
              class="font-title flex h-full w-full flex-col items-center justify-center gap-4 bg-(--color-description)/10 text-xl text-(--color-description)"
            >
              <UIcon name="streamline-freehand:movies-reel-rating" />
              Fandex
            </div>
          </div>

          <div class="flex-1 space-y-4">
            <h3 class="font-medium">{{ season.title ?? `Saison ${index + 1}` }}</h3>
            <p class="text-sm text-(--color-description)">
              {{ `${season.episode_count} ${season.episode_count === 1 ? 'épisode' : 'épisodes'}` }}
            </p>

            <p class="flex items-center gap-1 text-sm text-(--color-description)">
              <span>Diffusion :</span>
              <NuxtTime v-if="season.aired_at" :datetime="season.aired_at" />
            </p>

            <p v-if="season.synopsis" class="text-sm text-(--color-description)">
              {{ season.synopsis }}
            </p>
          </div>
        </div>
      </section>
    </div>
  </div>
</template>

<style scoped>
.hero-bg {
  position: absolute;
  inset: 0;
  background: linear-gradient(
    to bottom,
    transparent 0%,
    color-mix(in srgb, var(--color-gradient-500) 50%, transparent) 70%,
    var(--color-gradient-600) 100%
  );
}
</style>
