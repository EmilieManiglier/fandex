<script setup lang="ts">
import { object, string } from 'yup';
import type { InferType } from 'yup';
import type { FormSubmitEvent } from '@nuxt/ui';
import { ROUTES } from '~/constants/routeNames';

useSeoMeta({
  title: 'Fandex - Mot de passe oublié',
  ogTitle: 'Fandex - Mot de passe oublié',
  description:
    'Recevez un lien par email pour réinitialiser le mot de passe de votre compte Fandex.',
  ogDescription:
    'Recevez un lien par email pour réinitialiser le mot de passe de votre compte Fandex.'
});

definePageMeta({ path: ROUTES.forgotPassword, layout: 'auth' });

const schema = object({
  email: string().email('Email invalide').required('Ce champ est requis')
});

const apiFetch = useApiFetchRaw();

const forgotPasswordForm = reactive({ email: '' });
const submitError = ref('');
const emailSent = ref(false);
const loading = ref(false);

// Called from a submit: $fetch, as useFetch must only be used during setup
async function handleSubmit(event: FormSubmitEvent<InferType<typeof schema>>) {
  submitError.value = '';
  loading.value = true;

  try {
    // Refresh the CSRF token first: a stale token would make the request be sent twice,
    // and both would count in the password reset rate limit
    await apiFetch('/csrf_tokens');
    // The API answers the same way whether the email is registered or not
    await apiFetch('/users/password', {
      method: 'POST',
      body: { user: { email: event.data.email } }
    });
    emailSent.value = true;
  } catch (error) {
    submitError.value =
      (error as { statusCode?: number }).statusCode === 429
        ? 'Trop de tentatives. Veuillez réessayer plus tard.'
        : 'Une erreur est survenue. Veuillez réessayer.';
  } finally {
    loading.value = false;
  }
}
</script>

<template>
  <div>
    <span class="text-secondary-400 mb-3 inline-block text-xs font-bold uppercase">
      Mot de passe oublié
    </span>
    <h1 class="heading-1 mb-3 font-bold text-pretty">Réinitialisez votre mot de passe</h1>

    <template v-if="emailSent">
      <p class="mb-8 text-gray-300" role="status">
        Si un compte est associé à <strong>{{ forgotPasswordForm.email }}</strong>, vous allez
        recevoir un email contenant un lien pour choisir un nouveau mot de passe. Pensez à vérifier
        vos spams.
      </p>
    </template>

    <template v-else>
      <h2 class="mb-8 text-gray-300">
        Saisissez l'adresse email de votre compte, nous vous enverrons un lien pour choisir un
        nouveau mot de passe
      </h2>

      <UForm
        :schema="schema"
        :state="forgotPasswordForm"
        class="flex w-full flex-col gap-8"
        @submit="handleSubmit"
      >
        <span v-if="submitError" class="text-error text-pretty-center text-sm" role="alert">
          {{ submitError }}
        </span>

        <UFormField label="Adresse email" name="email" class="w-full">
          <UInput
            v-model="forgotPasswordForm.email"
            type="email"
            icon="lucide:mail"
            placeholder="email@exemple.fr"
            class="w-full"
            autocomplete="email"
            :ui="{ base: 'pl-10!' }"
          />
        </UFormField>

        <UButton type="submit" class="w-full" trailing-icon="lucide:arrow-right" :loading="loading">
          Envoyer le lien
        </UButton>
      </UForm>
    </template>

    <UButton :to="ROUTES.login" class="mx-auto my-6" variant="ghost">
      Retour à la connexion
    </UButton>
  </div>
</template>
