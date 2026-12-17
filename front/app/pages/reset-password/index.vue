<script setup lang="ts">
import { toast } from '@yusufceng1z/ding-vue';
import { object, string, ref as yupRef } from 'yup';
import type { InferType } from 'yup';
import type { FormSubmitEvent } from '@nuxt/ui';
import { ROUTES } from '~/constants/routeNames';

useSeoMeta({
  title: 'Fandex - Nouveau mot de passe',
  ogTitle: 'Fandex - Nouveau mot de passe',
  description: 'Choisissez un nouveau mot de passe pour votre compte Fandex.',
  ogDescription: 'Choisissez un nouveau mot de passe pour votre compte Fandex.',
  robots: 'noindex'
});

definePageMeta({ path: ROUTES.resetPassword, layout: 'auth' });

const route = useRoute();
const router = useRouter();
const apiFetch = useApiFetchRaw();

const token = ref(typeof route.query.token === 'string' ? route.query.token : '');

// Remove the token from the address bar and the browser history once it is read
onMounted(() => {
  if (route.query.token) router.replace({ query: {} });
});

const schema = object({
  password: string()
    .min(6, 'Le mot de passe doit comporter au moins 6 caractères')
    .required('Ce champ est requis'),
  passwordConfirmation: string()
    .required('Ce champ est requis')
    .oneOf([yupRef('password')], 'Les mots de passe doivent correspondre')
});

const resetPasswordForm = reactive({ password: '', passwordConfirmation: '' });
const submitError = ref('');
const tokenExpired = ref(false);
const loading = ref(false);

// Called from a submit: $fetch, as useFetch must only be used during setup
async function handleSubmit(event: FormSubmitEvent<InferType<typeof schema>>) {
  submitError.value = '';
  tokenExpired.value = false;
  loading.value = true;

  try {
    await apiFetch('/users/password', {
      method: 'PUT',
      body: {
        user: {
          reset_password_token: token.value,
          password: event.data.password,
          password_confirmation: event.data.passwordConfirmation
        }
      }
    });
  } catch (error) {
    const { data } = error as { data?: { errors?: Record<string, string[]> } };
    tokenExpired.value = Boolean(data?.errors?.reset_password_token);
    submitError.value = tokenExpired.value
      ? 'Ce lien est invalide ou a expiré. Veuillez refaire une demande.'
      : 'Une erreur est survenue. Veuillez réessayer.';
    return;
  } finally {
    loading.value = false;
  }

  toast.success('Succès', { description: 'Votre mot de passe a été modifié.' });

  await navigateTo(ROUTES.login);
}
</script>

<template>
  <div>
    <span class="text-secondary-400 mb-3 inline-block text-xs font-bold uppercase">
      Nouveau mot de passe
    </span>
    <h1 class="heading-1 mb-3 font-bold text-pretty">Choisissez un nouveau mot de passe</h1>

    <template v-if="!token">
      <p class="mb-8 text-gray-300" role="alert">
        Ce lien est invalide. Veuillez refaire une demande de réinitialisation.
      </p>
      <UButton :to="ROUTES.forgotPassword" class="w-fit" trailing-icon="lucide:arrow-right">
        Mot de passe oublié
      </UButton>
    </template>

    <UForm
      v-else
      :schema="schema"
      :state="resetPasswordForm"
      class="mt-5 flex w-full flex-col gap-8"
      @submit="handleSubmit"
    >
      <span v-if="submitError" class="text-error text-pretty-center text-sm" role="alert">
        {{ submitError }}
        <NuxtLink v-if="tokenExpired" :to="ROUTES.forgotPassword" class="underline">
          Refaire une demande
        </NuxtLink>
      </span>

      <FormPasswordInput
        v-model="resetPasswordForm.password"
        name="password"
        label="Nouveau mot de passe"
        required
        auto-complete="new-password"
      />
      <FormPasswordInput
        v-model="resetPasswordForm.passwordConfirmation"
        name="passwordConfirmation"
        label="Confirmation du mot de passe"
        required
        auto-complete="new-password"
      />

      <UButton type="submit" class="w-full" trailing-icon="lucide:arrow-right" :loading="loading">
        Modifier mon mot de passe
      </UButton>
    </UForm>

    <NuxtLink
      :to="ROUTES.login"
      class="link-hover-dotted mx-auto mt-12 mb-4 block w-fit text-sm text-gray-300"
    >
      Retour à la connexion
    </NuxtLink>
  </div>
</template>
