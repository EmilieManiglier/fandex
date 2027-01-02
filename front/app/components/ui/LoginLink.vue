<script setup lang="ts">
import { ROUTES } from '~/constants/routeNames';
</script>

<template>
  <NuxtLink
    :to="ROUTES.login"
    class="text-primary font-semibold underline underline-offset-2 hover:no-underline"
  >
    <slot>Connectez-vous</slot>
  </NuxtLink>
</template>
