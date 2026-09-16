<script setup lang="ts">
import { ROUTES } from '~/constants/routeNames';
import type { List } from '~/types/list';

definePageMeta({ path: '/profil', layout: 'profile-layout' });

const authStore = useAuthStore();
const { currentUser } = storeToRefs(authStore);

if (!currentUser.value) {
  throw createError({ status: 404, fatal: true });
}

const { favoritesList, fetchFavorites } = useFavorites();
const { data: listsData } = await useApiFetch<{ lists: List[] }>('/lists');

const lists = computed(() => listsData.value?.lists ?? []);
const favoriteWorks = computed(() => favoritesList.value?.works?.slice(0, 4) ?? []);
const previewLists = computed(() => lists.value.filter((list) => !list.is_auto_list).slice(0, 3));

onMounted(() => {
  if (currentUser.value) fetchFavorites();
});
</script>

<template>
  <section class="max-lg:p-4 lg:mb-12">
    <div class="mb-5 flex items-center justify-between gap-4">
      <h2 class="title-lg">Mes favoris</h2>
      <UButton variant="link" trailing-icon="lucide:arrow-right" :to="ROUTES.profileFavorites">
        Voir tout
      </UButton>
    </div>

    <div v-if="favoriteWorks.length" class="flex flex-wrap gap-4 lg:gap-6">
      <WorkCard
        v-for="work in favoriteWorks"
        :key="work.slug"
        :work="work"
        class="h-50 w-35 md:h-64 md:w-48 lg:h-80 lg:w-52"
      />
    </div>
    <p v-else class="border-border rounded-xl border border-dashed p-5 text-sm text-gray-300">
      Ajoutez des œuvres à vos favoris pour les retrouver ici.
    </p>
  </section>

  <section class="max-lg:p-4">
    <div class="mb-5 flex items-center justify-between gap-4">
      <h2 class="title-lg">Mes listes</h2>
      <UButton variant="link" trailing-icon="lucide:arrow-right" :to="ROUTES.profileLists">
        Gérer mes listes
      </UButton>
    </div>

    <div v-if="previewLists.length" class="grid grid-cols-1 gap-6 sm:grid-cols-3">
      <NuxtLink
        v-for="list in previewLists"
        :key="list.slug"
        :to="`${ROUTES.profileLists}/${list.slug}`"
        class="group hover:border-primary-400 border-border bg-surface-elevated overflow-hidden rounded-xl border transition duration-200 hover:-translate-y-0.5"
      >
        <div
          v-if="list.works && list.works.length >= 3"
          class="bg-surface-light grid h-32 grid-cols-3"
        >
          <NuxtImg
            v-for="work in list.works.slice(0, 3)"
            :key="work.slug"
            :src="work.poster ?? undefined"
            :alt="work.title"
            width="160"
            height="220"
            class="h-full w-full object-cover"
          />
        </div>
        <div v-else class="bg-surface-light grid h-32 place-items-center text-gray-400">
          <UIcon name="lucide:book-marked" class="h-8 w-8" />
        </div>
        <h3 class="mt-3 px-3.5 font-bold">{{ list.name }}</h3>
        <p class="text-secondary-400 px-3.5 pb-3.5 text-xs">
          {{ list.works_count }} œuvre{{ list.works_count > 1 ? 's' : '' }}
        </p>
      </NuxtLink>
    </div>
    <p v-else class="border-border rounded-xl border border-dashed p-5 text-sm text-gray-300">
      Créez votre première liste pour organiser vos œuvres.
    </p>
  </section>
</template>
