<script setup lang="ts">
import { ROUTES } from '~/constants/routeNames';
import type { CastMember, WorkType } from '~/types/work';

const props = defineProps<{ cast: CastMember[]; workType: WorkType }>();

// Animes are voiced by seiyuu, the other works played by actors
const title = computed(() => (props.workType === 'anime' ? 'Seiyuu' : 'Distribution'));

const { fadeStyle } = useScrollFade(useTemplateRef('castList'), '6rem');

// A photo that fails to load (e.g. TMDB down) is replaced by the placeholder, like a missing one
const failedPhotos = ref(new Set<string>());

const NuxtLink = resolveComponent('NuxtLink');
// The page of a person is reached by the slug of their name, or by TMDB id when the name is not romanized
const personLink = (member: CastMember) =>
  member.id ? { is: NuxtLink, to: `${ROUTES.people}/${member.slug ?? member.id}` } : { is: 'div' };
</script>

<template>
  <section aria-labelledby="work-cast-title" class="app-container pt-0! pb-12">
    <p class="subtext border-border mb-1 border-t pt-12">Casting</p>
    <h2 id="work-cast-title" class="heading-2 mb-6 font-bold">{{ title }}</h2>

    <ul
      ref="castList"
      class="no-scrollbar scroll-fade flex gap-4 overflow-x-auto pb-2"
      :style="fadeStyle"
    >
      <li
        v-for="(member, index) in props.cast"
        :key="member.id ?? `${member.name}-${index}`"
        class="shrink-0"
      >
        <component
          :is="personLink(member).is"
          :to="personLink(member).to"
          class="group flex w-28 flex-col items-center gap-2 text-center"
        >
          <NuxtImg
            v-if="member.photo && !failedPhotos.has(member.photo)"
            :src="member.photo"
            alt=""
            width="112"
            height="112"
            loading="lazy"
            class="border-border size-24 rounded-full border object-cover transition"
            :class="{ 'group-hover:opacity-80': member.id }"
            @error="failedPhotos.add(member.photo)"
          />
          <div
            v-else
            class="border-border bg-surface-elevated flex-center-center size-24 rounded-full border"
          >
            <UIcon name="lucide:user-round" class="size-10 text-gray-400" aria-hidden="true" />
          </div>

          <span
            class="line-clamp-2 text-sm font-semibold underline-offset-2"
            :class="{ 'group-hover:underline': member.id }"
          >
            {{ member.name }}
          </span>
          <span v-if="member.character" class="line-clamp-2 text-xs text-gray-300">
            {{ member.character }}
          </span>
        </component>
      </li>
    </ul>
  </section>
</template>
