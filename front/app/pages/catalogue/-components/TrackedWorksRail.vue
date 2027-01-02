<script setup lang="ts">
import { ROUTES } from '~/constants/routeNames';
import ItemTrackingPanel from './ItemTrackingPanel.vue';

export type RailItem = {
  slug: string;
  title: string;
  poster: string | null;
  global_rating?: number | null;
  watched?: boolean | null;
  to_watch?: boolean | null;
  user_rating?: number | null;
  // Favorites hold main works only: null for a season
  favorite: boolean | null;
};

// currentSlug: the work of the page, followed from its own tracking panel rather than from the rail.
// wide: the minimum width of a card from md up, the rail scrolling when they do not fit.
const props = defineProps<{ items: RailItem[]; currentSlug: string; wide?: boolean }>();
const emit = defineEmits<{ changed: [] }>();

const showAll = defineModel<boolean>('showAll', { default: false });

const { currentUser } = storeToRefs(useAuthStore());

const openItem = ref<RailItem | null>(null);

function toggle(item: RailItem) {
  openItem.value = openItem.value?.slug === item.slug ? null : item;
}

// Closing the panel brings the focus back to the button that opened it, unless the user clicked elsewhere
function close({ restoreFocus = true } = {}) {
  const slug = openItem.value?.slug;
  openItem.value = null;
  if (restoreFocus) nextTick(() => document.getElementById(`track-${slug}`)?.focus());
}

const formatScore = (score: number) =>
  Number(score).toLocaleString('fr-FR', { minimumFractionDigits: 1, maximumFractionDigits: 1 });

const isCurrent = (item: RailItem) => item.slug === props.currentSlug;
const isOpen = (item: RailItem) => openItem.value?.slug === item.slug;
</script>

<template>
  <div>
    <ul
      class="no-scrollbar flex gap-x-3.5 gap-y-5 overflow-x-auto py-1 max-md:-mx-4 max-md:px-4 md:-m-1 md:gap-5 md:p-1"
      :class="showAll ? 'flex-wrap' : 'flex-nowrap'"
    >
      <li
        v-for="item in items"
        :key="item.slug"
        class="flex w-39 shrink-0 flex-col gap-2.5 md:w-auto md:grow md:flex-row md:gap-4"
        :class="wide ? 'md:basis-85' : 'md:basis-71'"
      >
        <div
          class="h-58.5 w-39 shrink-0 overflow-hidden rounded-[10px] outline-2 outline-offset-2 md:h-56.25 md:w-37.5"
          :class="isOpen(item) ? 'outline-primary' : 'outline-transparent'"
        >
          <WorkPoster
            :src="item.poster"
            :alt="item.title"
            loading="lazy"
            width="150"
            height="225"
            class="h-full w-full object-cover"
          />
        </div>

        <div class="flex min-w-0 flex-1 flex-col gap-1">
          <h3 class="leading-snug font-semibold">
            <span v-if="isCurrent(item)">{{ item.title }}</span>
            <NuxtLink v-else :to="`${ROUTES.catalogue}/${item.slug}`" class="hover:underline">
              {{ item.title }}
            </NuxtLink>
          </h3>
          <p class="text-sm text-gray-400">
            <slot name="meta" :item="item" />
          </p>

          <div class="mt-auto flex flex-col gap-2 pt-1">
            <div class="flex min-h-5.5 items-center gap-2.5">
              <span
                v-if="item.watched"
                class="text-secondary inline-flex"
                role="img"
                aria-label="Vu"
              >
                <UIcon name="lucide:circle-check" class="size-5" />
              </span>
              <span
                v-if="item.favorite"
                class="text-error-light inline-flex"
                role="img"
                aria-label="Favori"
              >
                <UIcon name="ic:round-favorite" class="size-5" />
              </span>
              <span
                v-if="item.to_watch"
                class="text-primary inline-flex"
                role="img"
                aria-label="À voir"
              >
                <UIcon name="lucide:bookmark" class="size-5" />
              </span>
              <span
                v-if="item.global_rating"
                class="text-warning inline-flex items-center gap-0.75 font-bold"
              >
                <UIcon name="i-ph-star-fill" class="size-4" aria-hidden="true" />
                <span class="sr-only">Note globale :</span>
                {{ formatScore(item.global_rating) }}
              </span>
            </div>

            <span
              v-if="isCurrent(item)"
              aria-current="page"
              class="text-primary flex h-11 items-center text-sm font-semibold"
            >
              Fiche actuelle
            </span>
            <button
              v-else-if="currentUser"
              :id="`track-${item.slug}`"
              data-tracking-trigger
              type="button"
              class="flex h-11 cursor-pointer items-center justify-between gap-2 rounded-[10px] border ps-3.5 pe-3 text-sm font-semibold whitespace-nowrap text-gray-100 transition-colors max-md:self-stretch md:self-start"
              :class="
                isOpen(item)
                  ? 'border-primary bg-primary-strong/25'
                  : 'border-border-strong hover:bg-surface-light'
              "
              :aria-expanded="isOpen(item)"
              :aria-label="`Mon suivi, ${item.title}`"
              @click="toggle(item)"
            >
              Mon suivi
              <UIcon
                name="lucide:chevron-down"
                class="size-4.5 transition-transform"
                :class="{ 'rotate-180': isOpen(item) }"
                aria-hidden="true"
              />
            </button>
          </div>
        </div>
      </li>
    </ul>

    <ItemTrackingPanel
      v-if="openItem"
      :slug="openItem.slug"
      :title="openItem.title"
      @close="close"
      @changed="emit('changed')"
    />
  </div>
</template>
