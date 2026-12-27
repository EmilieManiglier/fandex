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
const isSavingReleaseEmails = ref(false);

watch(
  () => JSON.stringify(currentUser.value?.hidden_content ?? {}),
  () => {
    hiddenContent.value = { ...currentUser.value?.hidden_content };
  },
  { immediate: true }
);

async function handleReleaseEmailsChange(enabled: boolean) {
  isSavingReleaseEmails.value = true;
  const saved = await authStore.updateReleaseEmailNotifications(enabled);
  isSavingReleaseEmails.value = false;

  if (!saved) toast.error('Impossible d’enregistrer vos préférences de notification');
  else toast.success(enabled ? 'Emails de sortie activés' : 'Emails de sortie désactivés');
}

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
        <h2 class="text-lg font-bold">Notifications</h2>
        <p class="text-sm text-gray-300">Soyez prévenu quand une œuvre de vos listes sort</p>
      </div>

      <!-- "deux semaines" must match User::INACTIVITY_DELAY in the API -->
      <USwitch
        :model-value="currentUser?.release_email_notifications ?? true"
        :disabled="isSavingReleaseEmails"
        label="Recevoir les sorties par email"
        description="Les sorties s’affichent toujours dans vos notifications sur Fandex. Si vous ne vous êtes pas connecté depuis deux semaines, elles vous sont aussi envoyées par email. Les alertes de sortie demandées sur une œuvre à venir sont toujours envoyées par email."
        :ui="{ root: 'min-h-11 items-center' }"
        @update:model-value="handleReleaseEmailsChange"
      />
    </div>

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
