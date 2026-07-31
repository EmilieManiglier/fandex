<script lang="ts" setup>
import { ROUTES } from '~/constants/routeNames';

definePageMeta({ path: ROUTES.search });
</script>

<template>
  <WorkList on-search-page />
</template>
