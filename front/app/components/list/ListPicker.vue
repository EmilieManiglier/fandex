<!-- Picks lists of the current user for a work: the default lists ("À voir", "Vu") first, then the custom ones -->
<script setup lang="ts">
import { defaultListLabel, TO_WATCH_SLUG, WATCHED_SLUG, type List } from '~/types/list';
import type { WorkType } from '~/types/work';

const {
  lists,
  workType,
  disabledHints = {},
  warnings = {}
} = defineProps<{
  // Default lists then custom lists, in the order they are displayed
  lists: List[];
  workType?: WorkType;
  // Lists that cannot be picked (e.g. already holding the work), by slug, with the reason shown under them
  disabledHints?: Record<string, string>;
  // Side effects of picking a list (e.g. leaving its exclusive default list), by slug
  warnings?: Record<string, string>;
}>();
const selectedSlugs = defineModel<string[]>({ required: true });

const defaultListIcons: Record<string, string> = {
  [TO_WATCH_SLUG]: 'lucide:clock',
  [WATCHED_SLUG]: 'lucide:circle-check'
};

const defaultLists = computed(() => lists.filter((list) => list.is_auto_list));
const customLists = computed(() => lists.filter((list) => !list.is_auto_list));

// Exclusivity only applies between two default lists: a custom list may reuse the slug of a deleted default list
function exclusiveListOf(list: List): List | undefined {
  if (!list.is_auto_list || !list.exclusive_list_slug) return undefined;

  return lists.find((other) => other.is_auto_list && other.slug === list.exclusive_list_slug);
}

function isSelected(list: List): boolean {
  return selectedSlugs.value.includes(list.slug);
}

function isDisabled(list: List): boolean {
  return list.slug in disabledHints;
}

function toggleList(list: List) {
  if (isDisabled(list)) return;

  const exclusiveSlug = exclusiveListOf(list)?.slug;
  selectedSlugs.value = isSelected(list)
    ? selectedSlugs.value.filter((slug) => slug !== list.slug)
    : [...selectedSlugs.value.filter((slug) => slug !== exclusiveSlug), list.slug];
}

function listLabel(list: List): string {
  return defaultListLabel(list, workType);
}

const LIST_BUTTON_CLASS =
  'transition-[background-color,border-color,box-shadow,transform] duration-200 enabled:active:scale-[0.97] disabled:cursor-not-allowed disabled:opacity-50';
const SELECTED_LIST_CLASS =
  'border-primary bg-primary/20 shadow-md shadow-primary/15 hover:bg-primary/25';
const IDLE_LIST_CLASS =
  'border-border bg-surface enabled:hover:border-primary/60 enabled:hover:bg-primary/10';

function listButtonClass(list: List): string {
  return `${LIST_BUTTON_CLASS} ${isSelected(list) ? SELECTED_LIST_CLASS : IDLE_LIST_CLASS}`;
}

function listDetail(list: List): string {
  const hint = disabledHints[list.slug];
  if (hint) return hint;
  return `${list.works_count} œuvre${list.works_count > 1 ? 's' : ''}`;
}
</script>

<template>
  <div>
    <template v-if="defaultLists.length">
      <p class="mb-2 text-sm font-bold text-gray-400">Suivi</p>

      <div class="mb-5 grid grid-cols-2 gap-2">
        <button
          v-for="list in defaultLists"
          :key="list.slug"
          type="button"
          class="group relative flex w-full cursor-pointer items-center gap-3 rounded-lg border px-4 py-3 text-left"
          :class="listButtonClass(list)"
          :aria-pressed="isSelected(list)"
          :disabled="isDisabled(list)"
          @click="toggleList(list)"
        >
          <span
            class="flex size-9 shrink-0 items-center justify-center rounded-full transition-colors duration-200"
            :class="
              isSelected(list)
                ? 'bg-primary-strong text-white'
                : 'bg-surface-light group-enabled:group-hover:text-primary text-gray-400'
            "
          >
            <UIcon :name="defaultListIcons[list.slug] ?? 'lucide:bookmark'" class="size-5" />
          </span>

          <span class="min-w-0">
            <span class="block truncate text-sm font-semibold">{{ listLabel(list) }}</span>
            <span
              class="block text-xs transition-colors duration-200"
              :class="isSelected(list) ? 'text-gray-300' : 'text-gray-400'"
            >
              {{ listDetail(list) }}
            </span>
            <span v-if="warnings[list.slug]" class="text-warning block text-xs">
              {{ warnings[list.slug] }}
            </span>
          </span>

          <Transition
            enter-active-class="motion-safe:animate-pop"
            leave-active-class="transition duration-150"
            leave-to-class="scale-50 opacity-0"
          >
            <span
              v-if="isSelected(list)"
              class="bg-primary-strong absolute top-2 right-2 flex size-5 items-center justify-center rounded-full text-white"
              aria-hidden="true"
            >
              <UIcon name="lucide:check" class="size-3.5" />
            </span>
          </Transition>
        </button>
      </div>
    </template>

    <p class="mb-2 text-sm font-bold text-gray-400">Mes listes</p>

    <div class="flex flex-col gap-2">
      <button
        v-for="list in customLists"
        :key="list.slug"
        type="button"
        class="flex w-full items-center gap-3 rounded-lg border px-4 py-3 text-left"
        :class="listButtonClass(list)"
        :aria-pressed="isSelected(list)"
        :disabled="isDisabled(list)"
        @click="toggleList(list)"
      >
        <span
          class="flex size-5 shrink-0 items-center justify-center rounded border transition-colors duration-200"
          :class="isSelected(list) ? 'border-primary-strong bg-primary-strong' : 'border-border'"
        >
          <Transition
            enter-active-class="motion-safe:animate-pop"
            leave-active-class="transition duration-150"
            leave-to-class="scale-50 opacity-0"
          >
            <UIcon v-if="isSelected(list)" name="lucide:check" class="size-3.5 text-white" />
          </Transition>
        </span>
        <span class="min-w-0">
          <span class="block truncate text-sm font-semibold">{{ list.name }}</span>
          <span
            class="block text-xs transition-colors duration-200"
            :class="isSelected(list) ? 'text-gray-300' : 'text-gray-400'"
          >
            {{ listDetail(list) }}
          </span>
          <span v-if="warnings[list.slug]" class="text-warning block text-xs">
            {{ warnings[list.slug] }}
          </span>
        </span>
      </button>

      <div
        v-if="!customLists.length"
        class="flex-center-center border-border flex-col rounded-lg border border-dashed p-4"
      >
        <UIcon name="lucide:library-big" class="mb-8 h-9 w-9" />

        <slot name="empty">
          <p class="mb-2 font-bold text-gray-300">Vous n'avez pas encore de listes</p>
          <p class="mb-8 text-center text-sm text-pretty text-gray-300">
            Créez votre première liste et ajoutez-y vos contenus préférés.
          </p>
        </slot>
      </div>
    </div>
  </div>
</template>
