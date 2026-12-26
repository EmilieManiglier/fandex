<script setup lang="ts">
import { object, string } from 'yup';
import type { InferType } from 'yup';
import type { FormSubmitEvent } from '@nuxt/ui';
import type { User } from '~/types/user';
import { useAuthStore } from '~/stores/auth';
import { ROUTES } from '~/constants/routeNames';
import { SUSPENDED_ACCOUNT_QUERY } from '~/composables/useApiFetch';

useSeoMeta({
  title: 'Fandex - Connexion',
  ogTitle: 'Fandex - Connexion',
  description:
    'Connectez-vous à Fandex pour retrouver vos listes, suivre vos oeuvres préférées et partager vos avis.',
  ogDescription:
    'Connectez-vous à Fandex pour retrouver vos listes, suivre vos oeuvres préférées et partager vos avis.'
});

definePageMeta({ path: ROUTES.login, layout: 'auth' });

const authStore = useAuthStore();

const schema = object({
  email: string().email('Email invalide').required('Ce champ est requis'),
  password: string().required('Ce champ est requis')
});

const loginForm = reactive({
  email: '',
  password: '',
  // Keeps the user signed in for 30 days instead of a day without visit
  rememberMe: false
});
const loginError = ref('');
// Suspended by an admin, on sign in or while browsing (see useApiFetch): the user must contact us
const accountSuspended = ref(useRoute().query.compte === SUSPENDED_ACCOUNT_QUERY.compte);

// Detected during the server rendering, the sign out of the API does not reach the browser:
// its session cookie is cleared here, so that a reactivation does not sign the user back in
onMounted(() => {
  if (!accountSuspended.value) return;

  useApiFetchRaw()('/users/sign_out', { method: 'DELETE' }).catch(() => {});
});

async function handleSubmit(event: FormSubmitEvent<InferType<typeof schema>>) {
  const { data, error } = await useApiFetch<User>('/users/sign_in', {
    method: 'POST',
    body: {
      user: {
        email: event.data.email,
        password: event.data.password,
        remember_me: loginForm.rememberMe
      }
    }
  });

  const reason = (error.value?.data as { reason?: string } | undefined)?.reason;

  // Right credentials, but the email is not confirmed yet: the user is asked for the code
  if (reason === 'unconfirmed') {
    await redirectToConfirmation(event.data.email);
    return;
  }

  accountSuspended.value = reason === 'suspended';
  loginError.value = '';
  if (accountSuspended.value) return;

  if (error.value || !data.value) {
    loginError.value = 'Mot de passe ou email incorrect';
    return;
  }

  authStore.setCurrentUser(data.value);

  await navigateTo(ROUTES.catalogue);
}
</script>

<template>
  <div>
    <span class="text-secondary-400 mb-3 inline-block text-xs font-bold uppercase">
      Bon retour sur Fandex
    </span>
    <h1 class="heading-1 mb-3 font-bold text-pretty">Connectez-vous à votre catalogue</h1>
    <h2 class="mb-8 text-gray-300">
      Retrouvez vos listes, vos favoris et toutes vos prochaines découvertes
    </h2>

    <UForm
      :schema="schema"
      :state="loginForm"
      class="flex w-full flex-col gap-8"
      @submit="handleSubmit"
    >
      <span v-if="accountSuspended" class="text-error text-pretty-center text-sm">
        Votre compte a été suspendu.
        <NuxtLink :to="ROUTES.contact" class="link-hover-dotted underline">Contactez-nous</NuxtLink>
        pour le récupérer.
      </span>
      <span v-else-if="loginError" class="text-error text-pretty-center text-sm">
        {{ loginError }}
      </span>

      <UFormField label="Adresse email" name="email" class="w-full">
        <UInput
          v-model="loginForm.email"
          type="email"
          icon="lucide:mail"
          placeholder="email@exemple.fr"
          class="w-full"
          autocomplete="email"
          :ui="{ base: 'pl-10!' }"
        />
      </UFormField>

      <div class="flex flex-col gap-2">
        <FormPasswordInput
          v-model="loginForm.password"
          label="Mot de passe"
          name="password"
          auto-complete="current-password"
        />
        <div class="flex flex-wrap items-center justify-between gap-2">
          <UCheckbox
            v-model="loginForm.rememberMe"
            label="Se souvenir de moi"
            :ui="{ label: 'text-sm font-normal text-gray-300' }"
          />
          <NuxtLink
            :to="ROUTES.forgotPassword"
            class="link-hover-dotted ml-auto w-fit text-sm text-gray-300"
          >
            Mot de passe oublié ?
          </NuxtLink>
        </div>
      </div>

      <UButton type="submit" class="w-full" trailing-icon="lucide:arrow-right">
        Se connecter
      </UButton>
    </UForm>

    <NuxtLink
      :to="ROUTES.register"
      class="link-hover-dotted mx-auto mt-12 mb-4 block w-fit text-sm text-gray-300"
    >
      Pas encore de compte ? S'inscrire
    </NuxtLink>
  </div>
</template>
