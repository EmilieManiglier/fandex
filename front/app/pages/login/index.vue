<script setup lang="ts">
import { object, string } from 'yup';
import type { InferType } from 'yup';
import type { FormSubmitEvent } from '@nuxt/ui';
import type { User } from '~/types/user';
import { useAuthStore } from '~/stores/auth';
import { ROUTES } from '~/constants/routeNames';
import MobilePosters from './-components/MobilePosters.vue';
import DesktopPosters from './-components/DesktopPosters.vue';

useSeoMeta({
  title: 'Fandex - Connexion',
  ogTitle: 'Fandex - Connexion',
  description:
    'Connectez-vous à Fandex pour retrouver vos listes, suivre vos oeuvres préférées et partager vos avis.',
  ogDescription:
    'Connectez-vous à Fandex pour retrouver vos listes, suivre vos oeuvres préférées et partager vos avis.'
});

definePageMeta({ path: ROUTES.login });

const authStore = useAuthStore();

const schema = object({
  email: string().email('Email invalide').required('Ce champ est requis'),
  password: string().required('Ce champ est requis')
});

const loginForm = reactive({
  email: '',
  password: ''
});
const showPassword = ref(false);
const loginError = ref('');

async function handleSubmit(event: FormSubmitEvent<InferType<typeof schema>>) {
  const { data, error } = await useApiFetch<User>('/users/sign_in', {
    method: 'POST',
    body: {
      user: {
        email: event.data.email,
        password: event.data.password
      }
    }
  });

  if (error.value || !data.value) {
    loginError.value = 'Mot de passe ou email incorrect';
    return;
  }

  authStore.setCurrentUser(data.value);

  await navigateTo('/');
}
</script>

<template>
  <section class="flex min-h-screen flex-col lg:flex-row">
    <div
      class="lg:bg-surface-elevated order-0 w-full p-4 max-lg:mb-12 lg:order-1 lg:overflow-hidden lg:p-8 2xl:p-16"
    >
      <NuxtLink to="/" class="font-title mb-8 block text-xl font-bold lg:hidden">Fandex</NuxtLink>

      <MobilePosters />
      <DesktopPosters />
    </div>

    <div
      class="flex max-w-120 shrink-0 flex-col justify-center p-4 max-lg:mx-auto lg:p-16 2xl:max-w-153"
    >
      <NuxtLink to="/" class="font-title hidden w-fit text-xl font-bold lg:block">Fandex</NuxtLink>

      <div class="flex h-full max-w-130 flex-col justify-center">
        <span class="text-secondary-400 mb-3 inline-block text-xs font-bold uppercase">
          Heureux de vous revoir
        </span>
        <h1 class="heading-1 mb-3 font-bold text-pretty">Reconnectez-vous à votre catalogue</h1>
        <h2 class="mb-8 text-gray-300">
          Retrouvez vos listes, vos favoris et toutes vos prochaines découvertes
        </h2>

        <UForm
          :schema="schema"
          :state="loginForm"
          class="flex w-full flex-col gap-8"
          @submit="handleSubmit"
        >
          <span v-if="loginError" class="text-error text-pretty-center text-sm">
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

          <UFormField label="Mot de passe" name="password" class="w-full">
            <UInput
              v-model="loginForm.password"
              :type="showPassword ? 'text' : 'password'"
              placeholder="********"
              icon="lucide:lock-keyhole"
              class="w-full"
              autocomplete="current-password"
              :ui="{ base: 'pl-10!' }"
            >
              <template #trailing>
                <UButton
                  color="neutral"
                  variant="link"
                  size="sm"
                  :icon="showPassword ? 'i-lucide-eye-off' : 'i-lucide-eye'"
                  :aria-label="
                    showPassword ? 'Masquer le mot de passe' : 'Afficher le mot de passe'
                  "
                  :aria-pressed="showPassword"
                  aria-controls="password"
                  @click="showPassword = !showPassword"
                />
              </template>
            </UInput>
          </UFormField>

          <UButton type="submit" class="w-full" trailing-icon="lucide:arrow-right">
            Se connecter
          </UButton>
        </UForm>

        <NuxtLink
          to="/inscription"
          class="link-hover-dotted mx-auto mt-12 mb-4 block w-fit text-sm text-gray-300"
        >
          Pas encore de compte ? S'inscrire
        </NuxtLink>
      </div>

      <span class="mt-2 inline-flex text-xs text-gray-300">
        &#169; {{ new Date().getFullYear() }} Fandex
      </span>
    </div>
  </section>
</template>
