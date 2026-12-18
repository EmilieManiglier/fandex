<script setup lang="ts">
import ColorSection from './-components/ColorSection.vue';
import CatalogSection from './-components/CatalogSection.vue';
import ButtonSection from './-components/ButtonSection.vue';
import TypoSection from './-components/TypoSection.vue';
import FormSection from './-components/FormSection.vue';
import ToastSection from './-components/ToastSection.vue';
</script>

<template>
  <div class="p-4 lg:p-16">
    <p class="text-primary mb-4 text-xs font-bold uppercase">Système de conception</p>
    <h1 class="title-3xl font-title mb-4">Fandex design Interface</h1>
    <p class="mb-16 max-w-4xl text-sm text-gray-300">
      Référentiel de design system pour la plateforme de catalogue multimédia. Disponible en thème
      sombre (par défaut) et en thème clair, avec des contrastes conformes au niveau WCAG AA.
    </p>

    <ColorSection />
    <TypoSection />
    <ButtonSection />
    <CatalogSection />
    <FormSection />
    <ToastSection />
  </div>
</template>
