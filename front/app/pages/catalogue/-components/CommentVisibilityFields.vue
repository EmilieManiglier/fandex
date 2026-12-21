<script lang="ts" setup>
import type { CommentVisibility } from '~/types/work';

const props = defineProps<{ moderated?: boolean }>();

const visibility = defineModel<CommentVisibility>('visibility', { required: true });
const spoiler = defineModel<boolean>('spoiler', { required: true });

const isPublic = computed({
  get: () => visibility.value === 'public',
  set: (value: boolean) => {
    visibility.value = value ? 'public' : 'private';
    // A private note is only read by its author: the spoiler warning is meaningless there
    if (!value) spoiler.value = false;
  }
});

// The label tells the current state, the hint what the toggle changes
const label = computed(() => (isPublic.value ? 'Commentaire public' : 'Commentaire privé'));

const hint = computed(() => {
  if (props.moderated) return 'Masqué par la modération : ce commentaire ne peut plus être publié';
  return isPublic.value
    ? 'Visible par toute la communauté. Désactivez pour le garder pour vous.'
    : 'Visible uniquement par vous. Activez pour le partager avec la communauté.';
});
</script>

<template>
  <div class="flex flex-col gap-3 sm:flex-row sm:items-start sm:gap-8">
    <USwitch v-model="isPublic" :label="label" :description="hint" :disabled="moderated" />

    <UCheckbox
      v-if="isPublic"
      v-model="spoiler"
      label="Tout le commentaire est un spoiler"
      description="Pour ne masquer qu’un passage, sélectionnez-le et utilisez le bouton spoiler de la barre d’outils"
    />
  </div>
</template>
