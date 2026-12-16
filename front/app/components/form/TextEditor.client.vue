<script setup lang="ts">
import type { EditorToolbarItem } from '@nuxt/ui';

const toolbarItems: EditorToolbarItem[] = [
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

const props = defineProps<{ modelValue: string }>();

const emit = defineEmits<{
  (e: 'update:modelValue', value: string): void;
}>();
</script>

<template>
  <UEditor
    class="editor-content"
    v-slot="{ editor }"
    :model-value="props.modelValue"
    @update:model-value="emit('update:modelValue', $event)"
    :ui="{
      base: 'w-full',
      content:
        'rounded-xl w-full border border-border bg-surface-elevated focus-within:border-primary [&>div]:min-h-35 [&>div]:p-3',
      root: 'flex! flex-col!'
    }"
  >
    <UEditorToolbar :editor="editor" :items="toolbarItems" />
  </UEditor>
</template>
