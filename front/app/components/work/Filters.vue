<script lang="ts" setup>
import type { Genre } from '~/types/work';
import { countryMap } from '~/utils/languageMapper';

const config = useRuntimeConfig();
const route = useRoute();
const router = useRouter();

const { data: genres, status } = await useLazyFetch(`${config.public.apiBaseUrl}/genres`, {
  key: 'work-genres',
  transform: (response: Genre[]) => {
    return response.map((genre) => ({
      label: genre.name,
      value: genre.slug
    }));
  }
});

const countriesOptions = computed(() => {
  return Object.entries(countryMap).map(([code, name]) => ({
    label: name,
    value: code
  }));
});

const statusOptions = [
  { label: 'En cours', value: 'ongoing' },
  { label: 'Terminé', value: 'finished' },
  { label: 'Annulé', value: 'cancelled' }
];
const ratingOrderOptions = [
  { label: 'Meilleure note', value: 'desc' },
  { label: 'Pire note', value: 'asc' }
];

// Initialize simple filters from URL
const selectedGenres = ref<{ label: string; value: string }[]>([]);
const selectedCountries = ref<{ label: string; value: string }[]>([]);
const selectedStatus = ref((route.query.status as string) || '');
const selectedRatingOrder = ref((route.query.rating as string) || '');

// Initialize countries from URL (countriesOptions is synchronous)
onMounted(() => {
  const queryCountries = route.query.countries;
  if (queryCountries) {
    const arr = Array.isArray(queryCountries) ? queryCountries : [queryCountries];
    selectedCountries.value = countriesOptions.value.filter((c) => arr.includes(c.value));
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
  countries: selectedCountries.value.map((c) => c.value),
  status: selectedStatus.value || undefined,
  rating: selectedRatingOrder.value || undefined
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

  // Reset to page 1 when filters change
  delete query.page;

  router.replace({ query });
});

const showClearBtn = computed(() => {
  return (
    selectedGenres.value.length > 0 ||
    selectedCountries.value.length > 0 ||
    selectedStatus.value !== '' ||
    selectedRatingOrder.value !== ''
  );
});

const resetFilters = () => {
  selectedGenres.value = [];
  selectedCountries.value = [];
  selectedStatus.value = '';
  selectedRatingOrder.value = '';
};
</script>

<template>
  <div class="my-6">
    <div class="flex items-center gap-4 mb-4">
      <div class="flex items-center gap-1">
        <UIcon name="carbon:global-filters" />
        <span class="text-sm">Filtres</span>
      </div>

      <UButton
        v-if="showClearBtn"
        variant="soft"
        trailing-icon="i-lucide-circle-x"
        color="error"
        @click="resetFilters"
      >
        <span class="text-sm">Effacer les filtres</span>
      </UButton>
    </div>

    <div class="flex items-center gap-4 flex-wrap">
      <USelectMenu
        v-model="selectedGenres"
        :items="genres"
        :loading="status === 'pending'"
        selected-icon="material-symbols:check-small"
        clear-icon="i-lucide-circle-x"
        class="rounded-full w-44"
        :class="{ 'with-selection': selectedGenres.length > 0 }"
        placeholder="Genres"
        :search-input="{
          placeholder: 'Rechercher...'
        }"
        multiple
        clear
      />

      <USelectMenu
        v-model="selectedCountries"
        :items="countriesOptions"
        :filter-fields="['label', 'value']"
        selected-icon="material-symbols:check-small"
        clear-icon="i-lucide-circle-x"
        class="rounded-full w-44"
        :class="{ 'with-selection': selectedCountries.length > 0 }"
        placeholder="Pays d'origine"
        :search-input="{
          placeholder: 'Rechercher...'
        }"
        multiple
        clear
      />

      <USelect
        v-model="selectedStatus"
        :items="statusOptions"
        placeholder="Statut"
        clear
        class="rounded-full w-32"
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

      <USelect
        v-model="selectedRatingOrder"
        :items="ratingOrderOptions"
        placeholder="Note"
        clear
        class="rounded-full w-32"
        :class="{ 'with-selection': selectedRatingOrder }"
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
    </div>
  </div>
</template>
