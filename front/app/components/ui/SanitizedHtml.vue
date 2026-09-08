<script setup lang="ts">
const props = defineProps<{ content: string }>();

const sanitizedContent = computed(() => sanitizeHtml(props.content ?? ''));
</script>

<template>
  <div v-if="sanitizedContent" class="html-content" v-html="sanitizedContent" />
</template>
