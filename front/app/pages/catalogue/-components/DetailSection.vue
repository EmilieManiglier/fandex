<script lang="ts" setup>
defineProps<{ id: string; eyebrow: string; title: string; meta?: string | null }>();
</script>

<template>
  <section
    :aria-labelledby="`${id}-title`"
    class="border-border flex flex-wrap gap-x-10 gap-y-5 border-t pt-8 md:pt-10"
  >
    <div
      class="flex min-w-0 flex-[0_1_clamp(220px,21vw,300px)] flex-col gap-3.5 max-md:basis-full max-md:flex-row max-md:items-end max-md:justify-between"
    >
      <div class="min-w-0">
        <p class="subtext text-sm font-semibold">{{ eyebrow }}</p>
        <h2 :id="`${id}-title`" class="heading-3 mt-1 font-bold">{{ title }}</h2>
        <p v-if="meta" class="mt-2 text-sm text-gray-300">{{ meta }}</p>
      </div>
      <slot name="rail" />
    </div>

    <div class="min-w-0 flex-[999_1_560px]">
      <slot />
    </div>
  </section>
</template>
