<script setup lang="ts">
import { ROUTES } from '~/constants/routeNames';
</script>

<template>
  <NuxtLink :to="ROUTES.home" class="inline-block shrink-0" aria-label="Fandex - Accueil">
    <img src="~/assets/img/logo-light.svg" alt="" class="light:hidden h-full w-auto" />
    <img src="~/assets/img/logo-dark.svg" alt="" class="light:block hidden h-full w-auto" />
  </NuxtLink>
</template>
