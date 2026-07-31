<script setup lang="ts">
import { object, string } from 'yup';
import type { InferType } from 'yup';
import type { FormSubmitEvent } from '@nuxt/ui';
import type { User } from '~/types/user';
import { useAuthStore } from '~/stores/auth';
import { ROUTES } from '~/constants/routeNames';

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
  <section class="p-4">
    <div
      class="shadow-card mx-auto my-12 flex max-w-md flex-col items-center gap-4 rounded-xl border border-(--color-border) bg-(--color-description)/10 p-6"
    >
      <h1 class="text-primary text-4xl font-bold uppercase">Fandex</h1>
      <h2 class="mb-4 text-sm">Connectez-vous pour retrouver vos listes</h2>

      <UForm
        :schema="schema"
        :state="loginForm"
        class="flex w-full flex-col gap-8"
        @submit="handleSubmit"
      >
        <span v-if="loginError" class="text-error text-pretty-center text-sm">{{
          loginError
        }}</span>

        <UFormField label="Email" name="email" class="w-full">
          <UInput
            v-model="loginForm.email"
            type="email"
            placeholder="email@exemple.fr"
            class="w-full"
            autocomplete="email"
          />
        </UFormField>

        <UFormField label="Mot de passe" name="password" class="w-full">
          <UInput
            v-model="loginForm.password"
            :type="showPassword ? 'text' : 'password'"
            placeholder="********"
            class="w-full"
            autocomplete="current-password"
          >
            <template #trailing>
              <UButton
                color="neutral"
                variant="link"
                size="sm"
                :icon="showPassword ? 'i-lucide-eye-off' : 'i-lucide-eye'"
                :aria-label="showPassword ? 'Masquer le mot de passe' : 'Afficher le mot de passe'"
                :aria-pressed="showPassword"
                aria-controls="password"
                @click="showPassword = !showPassword"
              />
            </template>
          </UInput>
        </UFormField>

        <UButton type="submit" class="btn-primary mx-auto w-fit"> Se connecter </UButton>
      </UForm>

      <div class="my-8 h-px w-full bg-(--color-description)/50" />

      <div class="flex items-center gap-2">
        <p class="text-sm">Pas encore de compte ?</p>
        <NuxtLink to="/inscription" class="text-primary text-sm font-medium">S'inscrire</NuxtLink>
      </div>
    </div>
  </section>
</template>
