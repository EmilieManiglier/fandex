<script setup lang="ts">
import { ROUTES } from '~/constants/routeNames';
import { workTypes } from '~/types/work';

definePageMeta({ path: `${ROUTES.movies}/:slug` });
</script>

<template>
  <WorkShow :work-type="workTypes.MOVIE!" />
</template>
