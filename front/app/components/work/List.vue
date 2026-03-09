<script setup lang="ts">
import { workTypeLabels, workTypes, type PaginatedWorks, type WorkType } from '~/types/work';

const props = defineProps<{ workType?: WorkType; onSearchPage?: boolean }>();

const workTypeName = computed(() =>
  props.onSearchPage || !props.workType ? 'contenus' : workTypeLabels[props.workType]
);

useSeoMeta({
  title: `Fandex - Explorez notre collection de ${workTypeName.value}`,
  ogTitle: `Fandex - Explorez notre collection de ${workTypeName.value}`,
  description: `Découvrez une vaste collection de ${workTypeName.value} sur Fandex. Suivez, notez et partagez vos avis sur vos ${workTypeName.value} préférés.`,
  ogDescription: `Découvrez une vaste collection de ${workTypeName.value} sur Fandex. Suivez, notez et partagez vos avis sur vos ${workTypeName.value} préférés.`
});

const route = useRoute();
const router = useRouter();

const searchTerm = ref((route.query.search as string) || '');
const debouncedSearch = ref(searchTerm.value);
let searchTimeout: ReturnType<typeof setTimeout> | null = null;

// Sync searchTerm when route.query.search changes externally (e.g., from Header search)
watch(
  () => route.query.search,
  (newSearch) => {
    const value = (newSearch as string) || '';
    if (value !== searchTerm.value) {
      searchTerm.value = value;
      debouncedSearch.value = value;
    }
  }
);

watch(searchTerm, (value) => {
  if (searchTimeout) clearTimeout(searchTimeout);
  searchTimeout = setTimeout(() => {
    debouncedSearch.value = value;
    currentPage.value = 1;
  }, 300);
});

const currentPage = computed({
  get: () => Number(route.query.page) || 1,
  set: (value) => {
    router.push({
      query: {
        ...route.query,
        page: value > 1 ? value : undefined,
        search: debouncedSearch.value || undefined
      }
    });
  }
});

watch(debouncedSearch, (value) => {
  router.push({
    query: {
      ...route.query,
      search: value || undefined,
      page: undefined
    }
  });
});

const filterGenres = computed(() => route.query.genres ?? []);
const filterCountries = computed(() => route.query.countries ?? []);
const filterStatus = computed(() => (route.query.status as string) || undefined);
const filterRating = computed(() => (route.query.rating as string) || undefined);

const pageContent = computed(() => {
  const typeLabel = props.workType ? workTypeLabels[props.workType] : 'Contenu';
  const title = props.onSearchPage ? 'Recherche' : `${typeLabel}s`;
  const subTitle = props.onSearchPage
    ? `Explorez la collection complète`
    : `Explorez la collection ${props.workType === workTypes.ANIME ? "d'" : 'de'} ${typeLabel.toLowerCase()}s`;
  const searchPlaceholder = `Rechercher ${props.workType === workTypes.SERIE ? 'une' : 'un'} ${typeLabel.toLowerCase()} par titre...`;

  return { title, subTitle, searchPlaceholder };
});

const { data: worksData } = await useApiFetch<PaginatedWorks>('/works', {
  query: {
    work_type: props.workType || undefined,
    latest: true,
    page: currentPage,
    search: debouncedSearch,
    genres: filterGenres,
    countries: filterCountries,
    status: filterStatus,
    rating: filterRating
  },
  watch: [currentPage, debouncedSearch, filterGenres, filterCountries, filterStatus, filterRating]
});
</script>

<template>
  <section class="p-6 max-w-5xl mx-auto xs:px-12 lg:py-12 xl:px-0">
    <h1 class="title-xl">{{ pageContent.title }}</h1>
    <h2 class="title-md font-normal text-(--color-description)/80">
      {{ pageContent.subTitle }}
    </h2>

    <UForm class="mt-8">
      <UInput
        v-model="searchTerm"
        :placeholder="pageContent.searchPlaceholder"
        trailing-icon="lets-icons:search-alt-duotone-line"
        class="w-full max-w-xl"
      >
        <template v-if="searchTerm?.length" #trailing>
          <UButton
            color="neutral"
            variant="link"
            size="sm"
            icon="i-lucide-circle-x"
            aria-label="Effacer la recherche"
            @click="searchTerm = ''"
          />
        </template>
      </UInput>
    </UForm>

    <WorkFilters />

    <p
      v-if="worksData && worksData.works.length === 0"
      class="text-pretty-center text-(--color-description) mt-12"
    >
      Aucun résultat trouvé, essayez d'ajuster vos filtres ou votre recherche.
    </p>

    <div
      v-else-if="worksData"
      class="grid grid-cols-2 sm:gap-6 sm:grid-cols-3 md:grid-cols-4 lg:grid-cols-5 gap-4 my-12"
    >
      <p
        class="col-span-2 sm:col-span-3 md:col-span-4 lg:col-span-5 text-sm text-(--color-description)"
      >
        {{ worksData.meta?.count ? worksData.meta.count : 'Aucun' }}
        résultat{{ worksData.meta?.count > 1 ? 's' : '' }}
      </p>

      <TransitionGroup name="work-list" tag="div" class="contents">
        <WorkCard v-for="work in worksData.works" :key="work.slug" :work="work" />
      </TransitionGroup>
    </div>

    <UPagination
      v-if="worksData && worksData.meta && worksData.meta.count > worksData.meta.limit"
      v-model:page="currentPage"
      :items-per-page="20"
      :total="worksData.meta.count"
      show-edges
      class="flex-center-center mb-6"
    />
  </section>
</template>

<style scoped>
.work-list-enter-active {
  transition: var(--transition-medium);
}

.work-list-enter-from {
  opacity: 0;
  transform: translateY(20px) scale(0.95);
}

.work-list-enter-to {
  opacity: 1;
  transform: translateY(0) scale(1);
}

.work-list-move {
  transition: none;
}
</style>
