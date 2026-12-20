<script lang="ts" setup>
// Poster of a work, replaced by a fallback when the work has none or when it fails to load (e.g. TMDB down).
// The attributes (width, height, class, loading...) apply to the image.
defineOptions({ inheritAttrs: false });

const { src } = defineProps<{ src?: string | null; alt: string }>();

const image = useTemplateRef<{ $el: HTMLImageElement }>('image');
const hasFailed = ref(false);

// An image rendered on the server can fail before hydration, without any error event left to catch: NuxtImg
// then flags it with a data-error attribute
function checkServerError() {
  const element = image.value?.$el;
  if (element?.dataset.error || (element?.complete && element.naturalWidth === 0))
    hasFailed.value = true;
}

onMounted(checkServerError);
watch(
  () => src,
  () => (hasFailed.value = false)
);
</script>

<template>
  <NuxtImg
    v-if="src && !hasFailed"
    ref="image"
    v-bind="$attrs"
    :src="src"
    :alt="alt"
    @error="hasFailed = true"
  />
  <slot v-else name="fallback">
    <WorkPosterFallback />
  </slot>
</template>
