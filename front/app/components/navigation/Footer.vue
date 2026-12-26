<script setup lang="ts">
import { ROUTES } from '~/constants/routeNames';
import { workTypeLabelPlurals, workTypes } from '~/types/work';

const formatLinks = Object.values(workTypes).map((type) => ({
  label: workTypeLabelPlurals[type],
  to: { path: ROUTES.catalogue, query: { work_type: type } }
}));

const legalLinks = [
  { label: 'Installer l’application', to: ROUTES.installApp },
  { label: 'Mentions légales', to: ROUTES.legalNotice },
  { label: 'CGU', to: ROUTES.terms },
  { label: 'Politique de confidentialité', to: ROUTES.privacyPolicy }
];
</script>

<template>
  <footer class="app-container flex flex-col justify-between gap-6 max-lg:pb-6 lg:flex-row">
    <div>
      <NavigationLogo class="h-7 lg:h-8" />
      <p class="mt-2 text-sm text-gray-300">
        Votre catalogue multimédia à portée de main à tout moment.
      </p>

      <div class="mt-6 flex flex-wrap items-center gap-x-4 gap-y-2">
        <p class="text-sm text-gray-300">Une question, une œuvre manquante ?</p>
        <UButton :to="ROUTES.contact" icon="lucide:mail" variant="outline">Nous contacter</UButton>
      </div>
    </div>

    <nav
      aria-label="Formats du catalogue"
      class="text-secondary flex flex-wrap items-center gap-1 text-sm font-bold uppercase"
    >
      <template v-for="(format, index) in formatLinks" :key="format.label">
        <UIcon v-if="index > 0" name="lucide:dot" class="h-4 w-4" aria-hidden="true" />
        <NuxtLink :to="format.to" class="underline-offset-2 hover:underline">
          {{ format.label }}
        </NuxtLink>
      </template>
    </nav>
  </footer>

  <div
    class="app-container flex flex-col gap-2 border-t border-gray-600 py-6 text-xs text-gray-300 max-lg:pb-32 sm:flex-row sm:items-center sm:justify-between"
  >
    <p>&copy; {{ new Date().getFullYear() }} Fandex. Tous droits réservés.</p>
    <nav aria-label="Informations légales" class="flex flex-wrap gap-x-6 gap-y-2">
      <NuxtLink
        v-for="link in legalLinks"
        :key="link.to"
        :to="link.to"
        class="hover:text-secondary underline underline-offset-2"
      >
        {{ link.label }}
      </NuxtLink>
    </nav>
  </div>
</template>
