<script lang="ts" setup>
import { type Work } from '~/types/work';
import type { ListableWork } from '~/composables/useAddToListModal';
import { useAuthStore } from '~/stores/auth';
import { ROUTES } from '~/constants/routeNames';
import type { FranchiseWork } from '~/types/franchise';
import DetailSection from './-components/DetailSection.vue';
import SectionCast from './-components/SectionCast.vue';
import SectionComments from './-components/SectionComments.vue';
import SectionFranchise from './-components/SectionFranchise.vue';
import SectionHero from './-components/SectionHero.vue';
import SectionSeasons from './-components/SectionSeasons.vue';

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

// The franchise of a season is the one of its main work, which stands for the page among the franchise works
const franchiseCurrentWork = computed<FranchiseWork>(() => work.value.parent_work ?? work.value);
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
  // The seasons and franchise works are tracked from the page too, their cards show the result
  const pageSlugs = [
    work.value.slug,
    work.value.parent_work?.slug,
    ...(work.value.seasons ?? []).map((season) => season.slug),
    ...(work.value.franchise?.works ?? []).map((franchiseWork) => franchiseWork.slug)
  ];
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
  />

  <div
    class="app-container work-page-container relative flex flex-col gap-9 pt-9! pb-16! md:gap-11 md:pt-14!"
  >
    <DetailSection id="work-synopsis" eyebrow="L’histoire" title="Synopsis">
      <SanitizedHtml
        v-if="work.synopsis"
        :content="work.synopsis"
        class="max-w-[68ch] text-pretty text-gray-200"
      />
      <p v-else class="text-gray-300">Aucun synopsis disponible pour ce contenu</p>
    </DetailSection>

    <SectionCast
      v-if="work.cast_members?.length"
      :cast="work.cast_members"
      :work-type="work.work_type"
    />

    <SectionSeasons
      v-if="showSeasons"
      :seasons="work.seasons"
      :main-title="work.parent_work?.title"
      :current-slug="work.slug"
      @changed="refreshWork()"
    />

    <SectionFranchise
      v-if="work.franchise?.slug && work.franchise?.works?.length"
      :franchise="work.franchise"
      :current-work="franchiseCurrentWork"
      @changed="refreshWork()"
    />

    <SectionComments
      :comments="comments"
      :count="commentsCount"
      :has-more="hasMoreComments"
      :loading="commentsLoading"
      :loading-more="commentsLoadingMore"
      :work-slug="work.slug"
      :work-title="work.title"
      @comment-added="addComment"
      @comment-deleted="removeComment"
      @comment-updated="updateComment"
      @load-more="loadMoreComments"
    />
  </div>
</template>
