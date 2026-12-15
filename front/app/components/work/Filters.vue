<script lang="ts" setup>
import type { Genre } from '~/types/work';

const config = useRuntimeConfig();
const route = useRoute();
const router = useRouter();
const authStore = useAuthStore();
const { currentUser } = storeToRefs(authStore);

const { data: genres, status } = await useLazyFetch(`${config.public.apiBaseUrl}/api/v1/genres`, {
  key: 'work-genres',
  transform: (response: Genre[]) => {
    return response.map((genre) => ({
      label: genre.name,
      value: genre.slug
    }));
  }
});

const languagesOptions = ref(getLanguageOptions());

const statusOptions = [
  { label: 'En cours', value: 'ongoing' },
  { label: 'Terminé', value: 'finished' },
  { label: 'Annulé', value: 'cancelled' },
  { label: 'À venir', value: 'upcoming' }
];
const ratingOrderOptions = [
  { label: 'Meilleure note', value: 'desc' },
  { label: 'Pire note', value: 'asc' }
];

// Initialize simple filters from URL
const selectedGenres = ref<{ label: string; value: string }[]>([]);
const selectedLanguages = ref<{ label: string; value: string }[]>([]);
const selectedStatus = ref((route.query.status as string) || '');
const selectedRatingOrder = ref((route.query.rating as string) || '');
const selectedPersonalRatingOrder = ref((route.query.user_rating as string) || '');

// Initialize countries from URL (languagesOptions is synchronous)
onMounted(() => {
  const queryCountries = route.query.countries;
  if (queryCountries) {
    const arr = Array.isArray(queryCountries) ? queryCountries : [queryCountries];
    selectedLanguages.value = languagesOptions.value.filter((c) => arr.includes(c.value));
  }
});

// Initialize genres from URL once async data is loaded
watch(
  genres,
  (newGenres) => {
    if (!newGenres?.length) return;
    const queryGenres = route.query.genres;
    if (queryGenres) {
      const arr = Array.isArray(queryGenres) ? queryGenres : [queryGenres];
      selectedGenres.value = newGenres.filter((g) => arr.includes(g.value));
    }
  },
  { immediate: true }
);

// Sync all filters to URL query params
const activeFilters = computed(() => ({
  genres: selectedGenres.value.map((g) => g.value),
  countries: selectedLanguages.value.map((c) => c.value),
  status: selectedStatus.value || undefined,
  rating: selectedRatingOrder.value || undefined,
  user_rating: currentUser.value ? selectedPersonalRatingOrder.value || undefined : undefined
}));

watch(activeFilters, (filters) => {
  const query = { ...route.query } as Record<string, string | string[]>;

  if (filters.genres.length) query.genres = filters.genres;
  else delete query.genres;

  if (filters.countries.length) query.countries = filters.countries;
  else delete query.countries;

  if (filters.status) query.status = filters.status;
  else delete query.status;

  if (filters.rating) query.rating = filters.rating;
  else delete query.rating;

  if (filters.user_rating) query.user_rating = filters.user_rating;
  else delete query.user_rating;

  // Reset to page 1 when filters change
  delete query.page;

  router.replace({ query });
});

const showClearBtn = computed(() => {
  return (
    selectedGenres.value.length > 0 ||
    selectedLanguages.value.length > 0 ||
    selectedStatus.value !== '' ||
    selectedRatingOrder.value !== '' ||
    !!activeFilters.value.user_rating
  );
});

const resetFilters = () => {
  selectedGenres.value = [];
  selectedLanguages.value = [];
  selectedStatus.value = '';
  selectedRatingOrder.value = '';
  selectedPersonalRatingOrder.value = '';
};

watch(currentUser, (user) => {
  if (!user) selectedPersonalRatingOrder.value = '';
});
</script>

<template>
  <div class="grid grid-cols-1 items-center gap-4 md:grid-cols-2">
    <UFormField label="Genres" class="w-full">
      <USelectMenu
        v-model="selectedGenres"
        :items="genres"
        :loading="status === 'pending'"
        selected-icon="material-symbols:check-small"
        clear-icon="i-lucide-circle-x"
        :class="{ 'with-selection': selectedGenres.length > 0 }"
        placeholder="Genres"
        :search-input="{
          placeholder: 'Rechercher...'
        }"
        :ui="{ base: 'pr-10!' }"
        multiple
        clear
      />
    </UFormField>

    <UFormField label="Langue d'origine" class="w-full">
      <USelectMenu
        v-model="selectedLanguages"
        :items="languagesOptions"
        :filter-fields="['label', 'value']"
        selected-icon="material-symbols:check-small"
        clear-icon="i-lucide-circle-x"
        :class="{ 'with-selection': selectedLanguages.length > 0 }"
        placeholder="Langue d'origine"
        :search-input="{
          placeholder: 'Rechercher...'
        }"
        multiple
        clear
      />
    </UFormField>

    <UFormField label="Statut" class="w-full">
      <USelect
        v-model="selectedStatus"
        :items="statusOptions"
        placeholder="Statut"
        clear
        :class="{ 'with-selection': selectedStatus }"
      >
        <template #trailing>
          <UButton
            v-if="selectedStatus"
            color="neutral"
            variant="link"
            size="sm"
            icon="i-lucide-circle-x"
            aria-label="Effacer le statut sélectionné"
            @click.stop="selectedStatus = ''"
            @pointerdown.stop
          />
        </template>
      </USelect>
    </UFormField>

    <div class="flex shrink-0 flex-col gap-4 md:flex-row">
      <UFormField label="Note globale" class="w-full">
        <USelect
          v-model="selectedRatingOrder"
          :items="ratingOrderOptions"
          placeholder="Note"
          clear
          :class="{ 'with-selection': selectedRatingOrder }"
          @update:model-value="selectedPersonalRatingOrder = ''"
        >
          <template #trailing>
            <UButton
              v-if="selectedRatingOrder"
              color="neutral"
              variant="link"
              size="sm"
              icon="i-lucide-circle-x"
              aria-label="Effacer l'ordre de notation sélectionné"
              @click.stop="selectedRatingOrder = ''"
              @pointerdown.stop
            />
          </template>
        </USelect>
      </UFormField>

      <UFormField label="Note personnelle" class="w-full">
        <UTooltip
          text="Créez un compte ou connectez-vous pour filtrer selon votre note personnelle."
          :delay-duration="0"
          :disabled="!!currentUser"
        >
          <div class="w-full" :tabindex="currentUser ? undefined : 0">
            <USelect
              v-model="selectedPersonalRatingOrder"
              :items="ratingOrderOptions"
              placeholder="Ma note"
              clear
              :disabled="!currentUser"
              :class="{ 'with-selection': selectedPersonalRatingOrder }"
              @update:model-value="selectedRatingOrder = ''"
            >
              <template #trailing>
                <UButton
                  v-if="selectedPersonalRatingOrder"
                  color="neutral"
                  variant="link"
                  size="sm"
                  icon="i-lucide-circle-x"
                  aria-label="Effacer l'ordre de notation personnelle sélectionné"
                  @click.stop="selectedPersonalRatingOrder = ''"
                  @pointerdown.stop
                />
              </template>
            </USelect>
          </div>
        </UTooltip>
      </UFormField>
    </div>

    <UButton
      v-if="showClearBtn"
      type="button"
      color="neutral"
      variant="ghost"
      icon="i-lucide-rotate-ccw"
      class="justify-self-end md:col-span-2"
      @click="resetFilters"
    >
      Réinitialiser les filtres
    </UButton>
  </div>
</template>
