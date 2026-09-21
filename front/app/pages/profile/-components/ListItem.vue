<script setup lang="ts">
import { ROUTES } from '~/constants/routeNames';
import type { List } from '~/types/list';

const props = defineProps<{ list: List; fullContent?: boolean }>();

const works = computed(() => {
  if (!props.list || !props.list.works) return [];
  return props.list.works.slice(0, 3);
});
</script>

<template>
  <NuxtLink :to="`${ROUTES.profileLists}/${list.slug}`" class="block h-full">
    <div
      class="group hover:border-primary-400 border-border bg-surface-elevated flex h-full flex-col overflow-hidden rounded-xl border transition duration-200"
      :class="{
        'md:grid md:grid-cols-12': fullContent
      }"
    >
      <div
        v-if="list.works && list.works.length"
        class="grid auto-rows-fr gap-2 p-2 md:col-span-4"
        :class="{
          'grid-cols-2': list.works.length === 2,
          'grid-cols-3': list.works.length >= 3,
          'md:h-full': fullContent
        }"
      >
        <div
          v-for="(work, index) in works"
          :key="work.slug"
          class="h-40 overflow-hidden"
          :class="{
            'rounded-lg': works.length === 1,
            'rounded-tl-lg rounded-bl-lg': index === 0 && list.works.length > 1,
            'rounded-tr-lg rounded-br-lg': index === works.length - 1
          }"
        >
          <NuxtImg
            :src="work.poster ?? undefined"
            :alt="work.title"
            width="160"
            height="220"
            class="h-full w-full object-cover"
          />
        </div>
      </div>

      <div
        v-else
        class="bg-surface-light flex-center-center h-40 shrink-0 text-gray-400 md:col-span-4"
      >
        <UIcon name="lucide:book-marked" class="h-8 w-8" />
      </div>

      <div class="flex h-full flex-col justify-between md:col-span-8">
        <div>
          <h3 class="mt-3 px-3.5 font-bold">{{ list.name }}</h3>

          <p v-if="list.description" class="mb-2 line-clamp-2 px-3.5 text-sm text-gray-400">
            {{ list.description }}
          </p>

          <p class="text-secondary px-3.5 pb-2 text-sm font-semibold">
            {{ list.works_count }} œuvre{{ list.works_count > 1 ? 's' : '' }}
          </p>
        </div>

        <span class="block px-3.5 pb-3.5 text-xs text-gray-400">
          Créée le
          <NuxtTime
            :datetime="list.created_at"
            locale="fr-FR"
            year="numeric"
            month="long"
            day="2-digit"
          />
        </span>
      </div>
    </div>
  </NuxtLink>
</template>
