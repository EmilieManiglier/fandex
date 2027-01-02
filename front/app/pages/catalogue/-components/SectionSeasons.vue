<script setup lang="ts">
import { progressUnitByWorkType, type Work } from '~/types/work';
import DetailSection from './DetailSection.vue';
import RailToggle from './RailToggle.vue';
import TrackedWorksRail, { type RailItem } from './TrackedWorksRail.vue';

// currentSlug: the season whose page is shown, among its sibling seasons
const props = defineProps<{ seasons: Work[]; mainTitle?: string | null; currentSlug: string }>();
const emit = defineEmits<{ changed: [] }>();

const showAll = ref(false);

const isRead = computed(
  () => progressUnitByWorkType[props.seasons[0]?.work_type ?? 'serie'] === 'chapter'
);

const unitsLabel = (count: number) =>
  isRead.value
    ? `${count} chapitre${count > 1 ? 's' : ''}`
    : `${count} épisode${count > 1 ? 's' : ''}`;

// The total is only given when every season knows its count, a partial sum would be misleading
const meta = computed(() => {
  const seasonsLabel = `${props.seasons.length} saison${props.seasons.length > 1 ? 's' : ''}`;
  const counts = props.seasons.map((season) => season.episode_count ?? season.chapter_count);
  if (counts.some((count) => !count)) return seasonsLabel;

  return `${seasonsLabel} · ${unitsLabel(counts.reduce<number>((sum, count) => sum + count!, 0))}`;
});

const details = (season: Work) => {
  const count = season.episode_count ?? season.chapter_count;
  return [season.release_year, count && unitsLabel(count)].filter(Boolean).join(' · ');
};

const bySlug = computed(() => new Map(props.seasons.map((season) => [season.slug, season])));

const items = computed<RailItem[]>(() =>
  props.seasons.map((season) => ({
    ...season,
    favorite: null
  }))
);
</script>

<template>
  <DetailSection
    id="work-seasons"
    eyebrow="Continuité de l’œuvre"
    :title="mainTitle ? `Saisons de ${mainTitle}` : 'Saisons'"
    :meta="meta"
  >
    <template v-if="seasons.length > 1" #rail>
      <RailToggle v-model="showAll" controls="work-seasons-list" :desktop="seasons.length > 3" />
    </template>

    <TrackedWorksRail
      id="work-seasons-list"
      v-model:show-all="showAll"
      :items="items"
      :current-slug="currentSlug"
      wide
      @changed="emit('changed')"
    >
      <template #meta="{ item }">{{ details(bySlug.get(item.slug)!) }}</template>
    </TrackedWorksRail>
  </DetailSection>
</template>
