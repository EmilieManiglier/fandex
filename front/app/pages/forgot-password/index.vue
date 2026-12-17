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

definePageMeta({ path: ROUTES.forgotPassword });

const schema = object({
  email: string().email('Email invalide').required('Ce champ est requis')
});

const forgotPasswordForm = reactive({ email: '' });
const submitError = ref('');
const emailSent = ref(false);
const loading = ref(false);

async function handleSubmit(event: FormSubmitEvent<InferType<typeof schema>>) {
  submitError.value = '';
  loading.value = true;

  const { error } = await useApiFetch('/users/password', {
    method: 'POST',
    body: { user: { email: event.data.email } }
  });

  loading.value = false;

  if (error.value?.statusCode === 429) {
    submitError.value = 'Trop de tentatives. Veuillez réessayer plus tard.';
    return;
  }

  // An unknown email returns a 422: show the same message to avoid disclosing registered emails
  if (error.value && error.value.statusCode !== 422) {
    submitError.value = 'Une erreur est survenue. Veuillez réessayer.';
    return;
  }

  emailSent.value = true;
}
</script>

<template>
  <section class="flex min-h-screen flex-col lg:flex-row">
    <div
      class="lg:bg-surface-elevated order-0 w-full p-4 max-lg:mb-12 lg:order-1 lg:overflow-hidden lg:p-8 2xl:p-16"
    >
      <NuxtLink to="/" class="font-title block text-xl font-bold lg:hidden">Fandex</NuxtLink>

      <AuthDesktopPosters />
    </div>

    <div
      class="flex max-w-120 shrink-0 flex-col justify-center p-4 max-lg:mx-auto lg:p-16 xl:max-w-160"
    >
      <NuxtLink to="/" class="font-title hidden w-fit text-xl font-bold lg:block">Fandex</NuxtLink>

      <div class="flex h-full max-w-130 flex-col justify-center">
        <span class="text-secondary-400 mb-3 inline-block text-xs font-bold uppercase">
          Mot de passe oublié
        </span>
        <h1 class="heading-1 mb-3 font-bold text-pretty">Réinitialisez votre mot de passe</h1>

        <template v-if="emailSent">
          <p class="mb-8 text-gray-300" role="status">
            Si un compte est associé à <strong>{{ forgotPasswordForm.email }}</strong>, vous allez
            recevoir un email contenant un lien pour choisir un nouveau mot de passe. Pensez à
            vérifier vos spams.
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

            <UButton
              type="submit"
              class="w-full"
              trailing-icon="lucide:arrow-right"
              :loading="loading"
            >
              Envoyer le lien
            </UButton>
          </UForm>
        </template>

        <UButton :to="ROUTES.login" class="mx-auto my-6" variant="ghost">
          Retour à la connexion
        </UButton>
      </div>

      <span class="mt-2 inline-flex text-xs text-gray-300">
        &#169; {{ new Date().getFullYear() }} Fandex
      </span>
    </div>
  </section>
</template>
