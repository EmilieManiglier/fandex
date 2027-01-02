<script lang="ts" setup>
import type { CommentVisibility } from '~/types/work';

const props = defineProps<{ moderated?: boolean }>();

const visibility = defineModel<CommentVisibility>('visibility', { required: true });
const spoiler = defineModel<boolean>('spoiler', { required: true });

const options: { value: CommentVisibility; label: string; icon: string; hint: string }[] = [
  {
    value: 'public',
    label: 'Public',
    icon: 'lucide:globe',
    hint: 'Visible par toute la communauté'
  },
  { value: 'private', label: 'Privé', icon: 'lucide:lock', hint: 'Visible uniquement par vous' }
];

function pick(value: CommentVisibility) {
  if (value === 'public' && props.moderated) return;

  visibility.value = value;
  // A private note is only read by its author: the spoiler warning is meaningless there
  if (value === 'private') spoiler.value = false;
}
</script>

<template>
  <div class="flex flex-wrap items-center gap-x-5 gap-y-2.5">
    <div role="group" aria-label="Visibilité" class="bg-surface flex gap-0.5 rounded-[10px] p-0.75">
      <button
        v-for="option in options"
        :key="option.value"
        type="button"
        class="flex h-9.5 cursor-pointer items-center gap-1.5 rounded-lg px-3 text-sm font-semibold transition-colors disabled:cursor-not-allowed disabled:opacity-50"
        :class="
          visibility === option.value
            ? 'bg-primary-strong/40 light:bg-primary-strong light:text-white text-gray-100'
            : 'text-gray-300 hover:text-gray-100'
        "
        :aria-pressed="visibility === option.value"
        :title="option.hint"
        :disabled="option.value === 'public' && moderated"
        @click="pick(option.value)"
      >
        <UIcon :name="option.icon" class="size-4 shrink-0" aria-hidden="true" />
        {{ option.label }}
      </button>
    </div>

    <UCheckbox
      v-if="visibility === 'public'"
      v-model="spoiler"
      label="Contient des spoilers"
      class="min-h-11 items-center"
    />

    <p v-if="moderated" class="text-error-light basis-full text-xs">
      Masqué par la modération : ce commentaire ne peut plus être publié
    </p>
  </div>
</template>
