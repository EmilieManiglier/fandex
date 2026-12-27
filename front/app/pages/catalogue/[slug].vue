<script lang="ts" setup>
import { type Work } from '~/types/work';
import type { ListableWork } from '~/composables/useAddToListModal';
import { useAuthStore } from '~/stores/auth';
import { ROUTES } from '~/constants/routeNames';
import SectionCast from './-components/SectionCast.vue';
import SectionComments from './-components/SectionComments.vue';
import SectionHero from './-components/SectionHero.vue';

const route = useRoute();
const authStore = useAuthStore();

const isAuthenticated = computed(() => !!authStore.currentUser);

const slug = computed(() => route.params.slug as string);
const { data, refresh: refreshWork } = await useApiFetch<Work>(`/works/${slug.value}`);

if (!data.value) {
  throw createError({ status: 404, fatal: true });
}

const work = computed(() => data.value!);

// A main work with a single season is followed from its own page: the season page leads back to it
if (work.value.parent_work && work.value.seasons?.length === 1) {
  await navigateTo(`${ROUTES.catalogue}/${work.value.parent_work.slug}`, { redirectCode: 301 });
}

// A single season has nothing more to show than its main work page, where it is rated and tracked
const showSeasons = computed(() => work.value.seasons?.length > 1);
const {
  comments,
  count: commentsCount,
  hasMore: hasMoreComments,
  loading: commentsLoading,
  loadingMore: commentsLoadingMore,
  load: loadComments,
  loadMore: loadMoreComments,
  add: addComment,
  update: updateComment,
  remove: removeComment
} = useWorkComments(slug);

// Comments are fetched on the client side only, so that the private ones of the user do not cause a hydration mismatch
onMounted(loadComments);

// Signing in adds the private comments of the user, signing out removes them
watch(isAuthenticated, loadComments);

// Whether a work changed elsewhere (a card, the lists modal, a component of the page) is shown on this page
function isShownOnPage(changedWork: ListableWork | null) {
  const pageSlugs = [work.value.slug, work.value.parent_work?.slug];
  const changedSlugs = [changedWork?.slug, changedWork?.parent_work?.slug];

  // A season card only knows the id of its main work, which default lists hold instead of the season
  const isSeasonOfPage =
    !!changedWork?.parent_work_id && changedWork.parent_work_id === work.value.id;

  return isSeasonOfPage || changedSlugs.some((slug) => slug && pageSlugs.includes(slug));
}

const { work: listedWork, savedAt: listsSavedAt } = useAddToListModal();
watch(listsSavedAt, () => {
  if (isShownOnPage(listedWork.value)) refreshWork();
});

const { lastChange: lastWorkChange } = useWorkChanged();
watch(lastWorkChange, (change) => {
  if (change && isShownOnPage(change.work)) refreshWork();
});

useSeoMeta({
  title: () => (work.value ? `${work.value.title} - Fandex` : 'Fandex'),
  description: () =>
    `Découvrez ${work.value?.title} sur Fandex, la plateforme de référence pour les fans de films, séries, animes et mangas`
});
</script>

<template>
  <div v-if="!work" class="flex-center-center min-h-dvh flex-col space-y-4 p-4 text-lg">
    <div class="flex-center-center bg-surface-elevated h-20 w-20 rounded-full">
      <UIcon name="streamline-freehand:server-error-404-not-found" class="size-10 text-gray-300" />
    </div>
    <p>Ce contenu n'existe pas</p>

    <UButton
      :to="ROUTES.catalogue"
      class="gap-1 rounded-full px-8 py-3.5"
      variant="outline"
      icon="material-symbols:arrow-left-alt-rounded"
    >
      Retour au catalogue
    </UButton>
  </div>

  <SectionHero
    :work="work"
    @rating-changed="refreshWork()"
    @progress-changed="(updated) => (data = updated)"
  >
    <section aria-labelledby="work-synopsis-title">
      <p class="subtext mb-1">L'histoire</p>
      <h2 id="work-synopsis-title" class="heading-2 mb-6 font-bold">Synopsis</h2>

      <SanitizedHtml
        v-if="work.synopsis"
        :content="work.synopsis"
        class="mb-4 max-w-5xl leading-relaxed text-gray-300"
      />
      <p v-else class="mb-4 max-w-3xl leading-relaxed text-gray-300">
        Aucun synopsis disponible pour ce contenu
      </p>
    </section>
  </SectionHero>

  <SectionCast
    v-if="work.cast_members?.length"
    :cast="work.cast_members"
    :work-type="work.work_type"
  />

  <section v-if="showSeasons" class="app-container pt-0! pb-12">
    <p class="subtext border-border mb-1 border-t pt-12">Continuité de l’œuvre</p>
    <h2 class="heading-2 mb-2 font-bold">
      Saisons{{ work.parent_work ? ` de ${work.parent_work.title}` : '' }}
    </h2>
    <span class="text-sm text-gray-300">
      {{ work.seasons.length }} saison{{ work.seasons.length > 1 ? 's' : '' }}
    </span>

    <div class="mt-6 grid grid-cols-2 gap-4 sm:grid-cols-3 sm:gap-6 md:grid-cols-4 lg:grid-cols-5">
      <WorkCard v-for="season in work.seasons" :key="season.slug" :work="season" />
    </div>
  </section>

  <section
    v-if="work.franchise?.slug && work.franchise?.works?.length"
    class="app-container pt-0! pb-12"
  >
    <p class="subtext border-border mb-1 border-t pt-12">Univers partagé</p>
    <h2 class="heading-2 mb-2 font-bold">Franchise {{ work.franchise.name }}</h2>
    <span class="text-sm text-gray-300">
      {{ work.franchise.works.length }} œuvre{{ work.franchise.works.length > 1 ? 's' : '' }} dans
      cet univers
    </span>

    <div class="mt-6 flex flex-wrap gap-6">
      <WorkCard
        v-for="franchiseWork in work.franchise.works"
        :key="franchiseWork.slug"
        :work="franchiseWork"
        fixed-size
      />
    </div>
  </section>

  <SectionComments
    :comments="comments"
    :count="commentsCount"
    :has-more="hasMoreComments"
    :loading="commentsLoading"
    :loading-more="commentsLoadingMore"
    :work-slug="work.slug"
    @comment-added="addComment"
    @comment-deleted="removeComment"
    @comment-updated="updateComment"
    @load-more="loadMoreComments"
  />
</template>
