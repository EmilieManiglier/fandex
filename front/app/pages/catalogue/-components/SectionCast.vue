<script setup lang="ts">
import { ROUTES } from '~/constants/routeNames';
import type { CastMember, WorkType } from '~/types/work';
import DetailSection from './DetailSection.vue';
import RailToggle from './RailToggle.vue';

const props = defineProps<{ cast: CastMember[]; workType: WorkType }>();

// Animes are voiced by seiyuu, the other works played by actors
const title = computed(() => (props.workType === 'anime' ? 'Seiyuu' : 'Distribution'));

// The cast scrolls in a single row, or is shown whole on several rows
const showAll = ref(false);
const rail = useTemplateRef<HTMLElement>('rail');

function scrollRail(direction: 1 | -1) {
  if (!rail.value) return;

  const reduceMotion = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
  rail.value.scrollBy({
    left: direction * rail.value.clientWidth * 0.8,
    behavior: reduceMotion ? 'auto' : 'smooth'
  });
}

// A photo that fails to load (e.g. TMDB down) is replaced by the initials, like a missing one
const failedPhotos = ref(new Set<string>());

const NuxtLink = resolveComponent('NuxtLink');
// The page of a person is reached by the slug of their name, or by TMDB id when the name is not romanized
const personLink = (member: CastMember) =>
  member.id ? { is: NuxtLink, to: `${ROUTES.people}/${member.slug ?? member.id}` } : { is: 'div' };

const railButtonClass =
  'border-border-strong bg-surface-elevated hover:bg-surface-light flex-center-center size-11 cursor-pointer rounded-full border text-gray-100 transition-colors';
</script>

<template>
  <DetailSection id="work-cast" eyebrow="Casting" :title="title">
    <template #rail>
      <div class="flex flex-wrap items-center gap-x-4 gap-y-2">
        <div v-if="!showAll" class="flex gap-2 max-md:hidden">
          <button
            type="button"
            :class="railButtonClass"
            aria-label="Précédents"
            @click="scrollRail(-1)"
          >
            <UIcon name="lucide:chevron-left" class="size-5" aria-hidden="true" />
          </button>
          <button
            type="button"
            :class="railButtonClass"
            aria-label="Suivants"
            @click="scrollRail(1)"
          >
            <UIcon name="lucide:chevron-right" class="size-5" aria-hidden="true" />
          </button>
        </div>
        <RailToggle v-model="showAll" controls="work-cast-list" desktop />
      </div>
    </template>

    <ul
      id="work-cast-list"
      ref="rail"
      class="no-scrollbar flex gap-x-3.25 gap-y-5 overflow-x-auto py-1 max-md:-mx-4 max-md:px-4 md:-m-1 md:gap-x-4.5 md:p-1"
      :class="showAll ? 'flex-wrap' : 'flex-nowrap'"
    >
      <li
        v-for="(member, index) in props.cast"
        :key="member.id ?? `${member.name}-${index}`"
        class="min-w-0 shrink-0"
        :class="showAll ? 'w-27 md:w-33.5' : 'w-30 md:w-35.5'"
      >
        <component
          :is="personLink(member).is"
          :to="personLink(member).to"
          class="group block rounded-xl"
        >
          <div class="bg-surface-light relative aspect-4/5 w-full overflow-hidden rounded-xl">
            <NuxtImg
              v-if="member.photo && !failedPhotos.has(member.photo)"
              :src="member.photo"
              alt=""
              width="284"
              height="355"
              loading="lazy"
              class="h-full w-full object-cover transition"
              :class="{ 'group-hover:opacity-80': member.id }"
              @error="failedPhotos.add(member.photo)"
            />
            <span
              v-else
              class="flex-center-center h-full w-full text-2xl font-semibold text-gray-300 uppercase"
              aria-hidden="true"
            >
              {{ nameInitials(member.name) }}
            </span>
          </div>

          <span
            class="mt-2.5 line-clamp-2 block leading-tight font-semibold underline-offset-2"
            :class="{ 'group-hover:underline': member.id }"
          >
            {{ member.name }}
          </span>
          <span
            v-if="member.character"
            class="mt-0.5 line-clamp-2 block text-sm leading-snug text-gray-400"
          >
            {{ member.character }}
          </span>
        </component>
      </li>
    </ul>
  </DetailSection>
</template>
