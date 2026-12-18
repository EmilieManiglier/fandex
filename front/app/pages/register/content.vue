<script setup lang="ts">
import { toast } from '@yusufceng1z/ding-vue';
import { ROUTES } from '~/constants/routeNames';
import type { HiddenContent } from '~/types/user';

useSeoMeta({
  title: 'Fandex - Choisissez vos contenus',
  ogTitle: 'Fandex - Choisissez vos contenus',
  description: 'Choisissez les types d’œuvres et les langues que vous souhaitez voir sur Fandex.',
  ogDescription: 'Choisissez les types d’œuvres et les langues que vous souhaitez voir sur Fandex.'
});

definePageMeta({
  path: ROUTES.registerContent,
  layout: 'auth',
  // The account is created at the first step: only a signed in user can choose their content
  middleware: () => {
    if (!useAuthStore().currentUser) return navigateTo(ROUTES.login);
  }
});

const authStore = useAuthStore();
const { currentUser } = storeToRefs(authStore);

const hiddenContent = ref<HiddenContent>({ ...currentUser.value?.hidden_content });
const isSubmitting = ref(false);

async function handleSubmit() {
  isSubmitting.value = true;
  const success = await authStore.updateHiddenContent(hiddenContent.value);
  isSubmitting.value = false;

  if (!success) {
    toast.error('Impossible d’enregistrer vos préférences de contenu');
    return;
  }

  await navigateTo(ROUTES.catalogue);
}
</script>

<template>
  <div>
    <span class="text-secondary-400 mb-3 inline-block text-xs font-bold uppercase">
      Étape 2 sur 2
    </span>
    <h1 class="heading-1 mb-3 font-bold text-pretty">Choisissez vos contenus</h1>
    <h2 class="mb-8 text-gray-300">
      Désactivez les types d'œuvres ou les langues qui ne vous intéressent pas. Vous pourrez changer
      d'avis à tout moment depuis votre profil.
    </h2>

    <form class="flex w-full flex-col gap-8" @submit.prevent="handleSubmit">
      <FormContentPreferences v-model="hiddenContent" />

      <div class="mb-12 flex flex-col-reverse gap-3 sm:flex-row">
        <UButton
          :to="ROUTES.catalogue"
          color="neutral"
          variant="outline"
          class="justify-center sm:w-auto"
          :disabled="isSubmitting"
        >
          Passer
        </UButton>
        <UButton
          type="submit"
          class="grow justify-center"
          trailing-icon="lucide:arrow-right"
          :loading="isSubmitting"
        >
          Découvrir le catalogue
        </UButton>
      </div>
    </form>
  </div>
</template>
