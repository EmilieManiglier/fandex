<script setup lang="ts">
import type { EditorToolbarItem } from '@nuxt/ui';

const baseToolbarItems: EditorToolbarItem<typeof spoilerEditorHandlers>[] = [
  { kind: 'mark', mark: 'bold', icon: 'i-lucide-bold' },
  { kind: 'mark', mark: 'italic', icon: 'i-lucide-italic' },
  { kind: 'mark', mark: 'underline', icon: 'i-lucide-underline' },
  { kind: 'heading', level: 1, icon: 'i-lucide-heading-1' },
  { kind: 'heading', level: 2, icon: 'i-lucide-heading-2' },
  { kind: 'bulletList', icon: 'i-lucide-list' },
  { kind: 'orderedList', icon: 'i-lucide-list-ordered' },
  { kind: 'blockquote', icon: 'i-lucide-quote' },
  { kind: 'link', icon: 'i-lucide-link' }
];

const spoilerToolbarItem: EditorToolbarItem<typeof spoilerEditorHandlers> = {
  kind: 'spoiler',
  icon: 'i-lucide-eye-off',
  'aria-label': 'Masquer le passage sélectionné (spoiler)',
  tooltip: { text: 'Spoiler : sélectionnez le passage à masquer' }
};

// spoiler: lets the author hide passages of the text, for the comments only
const props = defineProps<{ modelValue: string; spoiler?: boolean; embedded?: boolean }>();

const editorUi = computed(() =>
  props.embedded
    ? {
        base: 'w-full',
        content: 'w-full [&>div]:min-h-45 [&>div]:px-4.5 [&>div]:py-4',
        root: 'flex! flex-col!'
      }
    : {
        base: 'w-full',
        content:
          'rounded-xl w-full border border-border bg-surface-elevated focus-within:border-primary [&>div]:min-h-35 [&>div]:p-3',
        root: 'flex! flex-col!'
      }
);

const toolbarUi = computed(() => ({
  root: props.embedded
    ? 'min-w-0 max-w-full border-b border-border px-2 py-1'
    : 'min-w-0 max-w-full',
  base: 'flex-wrap',
  group: 'flex-wrap'
}));

const emit = defineEmits<{
  (e: 'update:modelValue', value: string): void;
}>();

const extensions = computed(() => (props.spoiler ? [SpoilerMark] : []));
const toolbarItems = computed(() =>
  props.spoiler ? [...baseToolbarItems, spoilerToolbarItem] : baseToolbarItems
);
</script>

<template>
  <UEditor
    class="editor-content"
    v-slot="{ editor }"
    :model-value="props.modelValue"
    :extensions="extensions"
    :handlers="spoilerEditorHandlers"
    @update:model-value="emit('update:modelValue', $event)"
    :ui="editorUi"
  >
    <UEditorToolbar :editor="editor" :items="toolbarItems" :ui="toolbarUi" />
  </UEditor>
</template>
