<script setup lang="ts">
import { ROUTES } from '~/constants/routeNames';
import { workTypes } from '~/types/work';

definePageMeta({ path: ROUTES.movies });
</script>

<template>
  <WorkList :work-type="workTypes.MOVIE!" />
</template>
