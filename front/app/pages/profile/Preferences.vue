<script setup lang="ts">
import { toast } from '@yusufceng1z/ding-vue';
import { ROUTES } from '~/constants/routeNames';
import type { HiddenContent } from '~/types/user';

definePageMeta({ path: ROUTES.profilePreferences, layout: 'profile-layout' });

useSeoMeta({
  title: 'Fandex - Mes préférences',
  ogTitle: 'Fandex - Mes préférences',
  description: 'Choisissez les contenus affichés sur Fandex.',
  ogDescription: 'Choisissez les contenus affichés sur Fandex.'
});

const authStore = useAuthStore();
const { currentUser } = storeToRefs(authStore);

const hiddenContent = ref<HiddenContent>({});
const isSubmittingContent = ref(false);

watch(
  () => JSON.stringify(currentUser.value?.hidden_content ?? {}),
  () => {
    hiddenContent.value = { ...currentUser.value?.hidden_content };
  },
  { immediate: true }
);

async function handleContentSubmit() {
  isSubmittingContent.value = true;
  const error = await authStore.updateHiddenContent(hiddenContent.value);
  isSubmittingContent.value = false;

  if (error) toast.error(error);
  else toast.success('Préférences de contenu mises à jour');
}
</script>

<template>
  <div class="space-y-6 max-lg:py-4">
    <h1 class="text-2xl font-bold">Mes préférences</h1>

    <div class="border-border bg-surface-elevated rounded-xl border p-6">
      <div class="mb-6 flex flex-wrap items-start justify-between gap-4">
        <h2 class="text-lg font-bold">Contenus affichés</h2>
        <p class="text-sm text-gray-300">
          Masquez les types d'œuvres ou les langues qui ne vous intéressent pas
        </p>
      </div>

      <form class="space-y-6" @submit.prevent="handleContentSubmit">
        <FormContentPreferences v-model="hiddenContent" />

        <p class="text-xs text-gray-300">
          Les œuvres masquées n'apparaissent plus dans le catalogue ni dans la recherche, mais
          restent dans vos listes.
        </p>

        <div class="flex justify-end">
          <UButton type="submit" :loading="isSubmittingContent">Sauvegarder</UButton>
        </div>
      </form>
    </div>
  </div>
</template>
