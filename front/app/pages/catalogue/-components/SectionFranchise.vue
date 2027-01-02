<script setup lang="ts">
import type { Franchise, FranchiseWork } from '~/types/franchise';
import DetailSection from './DetailSection.vue';
import RailToggle from './RailToggle.vue';
import TrackedWorksRail, { type RailItem } from './TrackedWorksRail.vue';

// currentWork: the main work of the page, which the API leaves out of the works of its franchise
const props = defineProps<{ franchise: Franchise; currentWork: FranchiseWork }>();
const emit = defineEmits<{ changed: [] }>();

const { isInFavorites } = useFavorites();
const showAll = ref(false);

const releaseTime = (work: FranchiseWork) =>
  work.release_date ? Date.parse(work.release_date) : Number.POSITIVE_INFINITY;

// In release order, the works without date last, like the API does
const works = computed(() =>
  [...(props.franchise.works ?? []), props.currentWork].sort(
    (a, b) => releaseTime(a) - releaseTime(b)
  )
);

const items = computed<RailItem[]>(() =>
  works.value.map((work) => ({
    ...work,
    favorite: isInFavorites(work.slug)
  }))
);

const meta = computed(
  () => `${works.value.length} œuvre${works.value.length > 1 ? 's' : ''} dans cet univers`
);

const years = computed(
  () =>
    new Map(
      works.value.map((work) => [
        work.slug,
        work.release_year ?? (work.release_date ? new Date(work.release_date).getFullYear() : null)
      ])
    )
);
</script>

<template>
  <DetailSection
    id="work-franchise"
    eyebrow="Univers partagé"
    :title="`Franchise ${franchise.name}`"
    :meta="meta"
  >
    <template v-if="works.length > 1" #rail>
      <RailToggle v-model="showAll" controls="work-franchise-list" :desktop="works.length > 3" />
    </template>

    <TrackedWorksRail
      id="work-franchise-list"
      v-model:show-all="showAll"
      :items="items"
      :current-slug="currentWork.slug"
      @changed="emit('changed')"
    >
      <template #meta="{ item }">{{ years.get(item.slug) }}</template>
    </TrackedWorksRail>
  </DetailSection>
</template>
