<script setup lang="ts">
import { workTypes, type PaginatedWorks } from '~/types/work';

useSeoMeta({
  title: 'Fandex - Explorez notre collection de séries',
  ogTitle: 'Fandex - Explorez notre collection de séries',
  description:
    'Découvrez une vaste collection de séries sur Fandex. Suivez, notez et partagez vos avis sur vos séries préférées.',
  ogDescription:
    'Découvrez une vaste collection de séries sur Fandex. Suivez, notez et partagez vos avis sur vos séries préférées.'
});

const route = useRoute();
const router = useRouter();

const searchTerm = ref((route.query.search as string) || '');
const debouncedSearch = ref(searchTerm.value);
let searchTimeout: ReturnType<typeof setTimeout> | null = null;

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

const { data: worksData } = await useApiFetch<PaginatedWorks>('/works', {
  query: {
    work_type: workTypes.SERIE,
    latest: true,
    page: currentPage,
    search: debouncedSearch
  },
  watch: [currentPage, debouncedSearch]
});
</script>

<template>
  <section class="p-6 max-w-5xl mx-auto lg:py-12 xl:px-0">
    <h1 class="title-xl">Séries</h1>
    <h2 class="title-md font-normal text-(--color-description)/80">
      Explorez notre collection de séries
    </h2>

    <UForm class="mt-8">
      <UInput
        v-model="searchTerm"
        placeholder="Rechercher une série par titre..."
        trailing-icon="ic:baseline-search"
        class="w-full max-w-xl"
      />
    </UForm>

    <div class="grid grid-cols-2 sm:grid-cols-3 md:grid-cols-4 lg:grid-cols-5 gap-4 md:gap-6 my-8">
      <WorkCard v-for="work in worksData?.works" :key="work.slug" :work="work" />
    </div>

    <UPagination
      v-if="worksData?.meta && worksData.meta.count > worksData.meta.limit"
      v-model:page="currentPage"
      :items-per-page="20"
      :total="worksData.meta.count"
      show-edges
      class="flex-center-center mb-6"
    />
  </section>
</template>
