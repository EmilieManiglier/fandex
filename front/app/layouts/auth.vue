<script setup lang="ts">
import { ROUTES } from '~/constants/routeNames';

const route = useRoute();

// Posters are hidden on mobile, except on the pages asking for them (see `showMobilePosters` page meta)
const showMobilePosters = computed(() => route.meta.showMobilePosters === true);

// Steps following the sign up leave the whole width to their content (see `hidePosters` page meta)
const hidePosters = computed(() => route.meta.hidePosters === true);
</script>

<template>
  <section v-if="hidePosters" class="flex min-h-screen flex-col p-4 lg:px-16">
    <div class="flex items-center justify-between gap-4">
      <NuxtLink :to="ROUTES.home" class="font-title text-xl font-bold">Fandex</NuxtLink>
      <ThemeToggle />
    </div>

    <div class="mx-auto flex w-full max-w-3xl grow flex-col justify-center py-12">
      <slot />
    </div>

    <span class="inline-flex text-xs text-gray-300">
      &#169; {{ new Date().getFullYear() }} Fandex
    </span>
  </section>

  <section v-else class="flex min-h-screen flex-col lg:flex-row">
    <div
      class="lg:bg-surface-elevated order-0 w-full p-4 max-lg:mb-12 lg:order-1 lg:overflow-hidden lg:p-8 2xl:p-16"
    >
      <div
        class="flex items-center justify-between gap-4 lg:hidden"
        :class="{ 'mb-8': showMobilePosters }"
      >
        <NuxtLink :to="ROUTES.home" class="font-title text-xl font-bold">Fandex</NuxtLink>
        <ThemeToggle />
      </div>

      <AuthMobilePosters v-if="showMobilePosters" />
      <AuthDesktopPosters>
        <template #actions>
          <ThemeToggle />
        </template>
      </AuthDesktopPosters>
    </div>

    <div
      class="flex max-w-120 shrink-0 flex-col justify-center p-4 max-lg:mx-auto lg:p-16 xl:max-w-160"
    >
      <NuxtLink :to="ROUTES.home" class="font-title hidden w-fit text-xl font-bold lg:block">
        Fandex
      </NuxtLink>

      <div class="flex h-full max-w-130 flex-col justify-center">
        <slot />
      </div>

      <span class="mt-2 inline-flex text-xs text-gray-300">
        &#169; {{ new Date().getFullYear() }} Fandex
      </span>
    </div>
  </section>
</template>
