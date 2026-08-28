<script setup lang="ts">
const props = defineProps<{ content: string }>();

const sanitizedContent = computed(() => sanitizeHtml(props.content ?? ''));
</script>

<template>
  <div v-if="sanitizedContent" class="html-content" v-html="sanitizedContent" />
</template>

<style>
.html-content {
  ul {
    list-style: disc;
    list-style-position: inside;
    padding-left: 1.25rem;
  }

  ol {
    list-style: decimal;
    list-style-position: inside;
    padding-left: 1.25rem;
  }

  p {
    margin-bottom: 1rem;
  }

  a {
    text-decoration: underline dotted;
    text-underline-offset: 0.25rem;
    color: var(--color-primary-light) !important;

    > * {
      color: var(--color-primary) !important;
    }

    &:hover {
      text-decoration: none;
    }
  }
}
</style>
