<script setup lang="ts">
import { toast } from '@yusufceng1z/ding-vue';
import { object, string, ref as yupRef } from 'yup';
import type { InferType } from 'yup';
import type { Form, FormSubmitEvent } from '@nuxt/ui';
import { ROUTES } from '~/constants/routeNames';

definePageMeta({ path: ROUTES.profileSecurity, layout: 'profile-layout' });

useSeoMeta({
  title: 'Fandex - Sécurité et données',
  ogTitle: 'Fandex - Sécurité et données',
  description: 'Modifiez votre mot de passe et téléchargez vos données personnelles sur Fandex.',
  ogDescription: 'Modifiez votre mot de passe et téléchargez vos données personnelles sur Fandex.'
});

const authStore = useAuthStore();

const passwordSchema = object({
  currentPassword: string().required('Ce champ est requis'),
  password: string()
    .min(6, 'Le mot de passe doit comporter au moins 6 caractères')
    .required('Ce champ est requis'),
  passwordConfirmation: string()
    .oneOf([yupRef('password')], 'Les mots de passe ne correspondent pas')
    .required('Ce champ est requis')
});

type PasswordFormState = InferType<typeof passwordSchema>;

const passwordForm = ref<Form<typeof passwordSchema> | null>(null);
const password = reactive<PasswordFormState>({
  currentPassword: '',
  password: '',
  passwordConfirmation: ''
});
const isSubmittingPassword = ref(false);

async function handlePasswordSubmit(event: FormSubmitEvent<PasswordFormState>) {
  isSubmittingPassword.value = true;

  const success = await authStore.updatePassword({
    currentPassword: event.data.currentPassword,
    password: event.data.password,
    passwordConfirmation: event.data.passwordConfirmation
  });

  isSubmittingPassword.value = false;

  if (success) toast.success('Mot de passe mis à jour');
  else toast.error('Impossible de mettre à jour le mot de passe');

  if (success) {
    password.currentPassword = '';
    password.password = '';
    password.passwordConfirmation = '';
    passwordForm.value?.clear();
  }
}

const isExportingData = ref(false);

type ExportFormat = 'html' | 'json';

async function downloadPersonalData(format: ExportFormat) {
  isExportingData.value = true;

  try {
    const data = await useApiFetchRaw()<Blob>(`/data_export.${format}`, { responseType: 'blob' });
    // Local date as YYYY-MM-DD, like the export itself: the UTC date would be the day before after midnight
    const today = new Date().toLocaleDateString('sv-SE');
    downloadBlob(data, `fandex-mes-donnees-${today}.${format}`);
  } catch (error) {
    const tooManyExports = (error as { statusCode?: number }).statusCode === 429;
    toast.error(
      tooManyExports
        ? 'Vous avez téléchargé vos données trop de fois. Veuillez réessayer dans une heure.'
        : 'Impossible de télécharger vos données. Veuillez réessayer plus tard.'
    );
  } finally {
    isExportingData.value = false;
  }
}

const exportFormats = [
  {
    label: 'Version lisible (HTML)',
    description: 'Pour consulter ou imprimer vos données',
    icon: 'lucide:file-text',
    onSelect: () => downloadPersonalData('html')
  },
  {
    label: 'Fichier de données (JSON)',
    description: 'Pour les réutiliser dans un autre service',
    icon: 'lucide:file-json',
    onSelect: () => downloadPersonalData('json')
  }
];
</script>

<template>
  <div class="space-y-6 max-lg:py-4">
    <h1 class="text-2xl font-bold">Sécurité et données</h1>

    <div class="border-border bg-surface-elevated rounded-xl border p-6">
      <div class="mb-6 flex flex-wrap items-start justify-between gap-4">
        <h2 class="text-lg font-bold">Modifier le mot de passe</h2>
        <p class="text-sm text-gray-300">Garantissez la sécurité de votre compte</p>
      </div>

      <UForm
        ref="passwordForm"
        :schema="passwordSchema"
        :state="password"
        class="space-y-6"
        @submit="handlePasswordSubmit"
      >
        <FormPasswordInput
          v-model="password.currentPassword"
          label="Mot de passe actuel"
          name="currentPassword"
          auto-complete="current-password"
        />

        <FormPasswordInput
          v-model="password.password"
          label="Nouveau mot de passe"
          name="password"
          auto-complete="new-password"
        />

        <FormPasswordInput
          v-model="password.passwordConfirmation"
          label="Confirmer le nouveau mot de passe"
          name="passwordConfirmation"
          auto-complete="new-password"
        />

        <div class="flex justify-end">
          <UButton type="submit" :loading="isSubmittingPassword">Modifier le mot de passe</UButton>
        </div>
      </UForm>
    </div>

    <div class="border-border bg-surface-elevated rounded-xl border p-6">
      <div class="mb-6 flex flex-wrap items-start justify-between gap-4">
        <h2 class="text-lg font-bold">Mes données</h2>
        <p class="text-sm text-gray-300">Récupérez une copie de vos données personnelles</p>
      </div>

      <p class="mb-6 text-sm text-gray-300">
        Le fichier contient les informations de votre compte, vos listes, vos notes, votre
        progression, vos dates de visionnage et vos commentaires.
      </p>

      <div class="flex justify-end">
        <UDropdownMenu :items="exportFormats" :content="{ align: 'end' }">
          <UButton
            icon="lucide:download"
            trailing-icon="lucide:chevron-down"
            :loading="isExportingData"
          >
            Télécharger mes données
          </UButton>
        </UDropdownMenu>
      </div>
    </div>
  </div>
</template>
