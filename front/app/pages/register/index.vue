<script setup lang="ts">
import { object, string, ref as yupRef } from 'yup';
import type { InferType } from 'yup';
import type { FormSubmitEvent } from '@nuxt/ui';
import { useDebounceFn } from '~/composables/useDebounce';
import { ROUTES } from '~/constants/routeNames';

const toast = useToast();

useSeoMeta({
  title: 'Fandex - Inscription',
  ogTitle: 'Fandex - Inscription',
  description:
    'Rejoignez Fandex pour suivre vos oeuvres préférées, noter et partager vos avis avec la communauté.',
  ogDescription:
    'Rejoignez Fandex pour suivre vos oeuvres préférées, noter et partager vos avis avec la communauté.'
});

definePageMeta({ path: ROUTES.register });

const usernameError = ref<string | null>(null);
const checkingUsername = ref(false);

const checkUsernameAvailability = useDebounceFn(async (username: string) => {
  if (!username || username.length < 3) {
    usernameError.value = null;
    return;
  }

  checkingUsername.value = true;
  const { data, error } = await useApiFetch<{ available: boolean }>('/users/check_username', {
    params: { username }
  });

  checkingUsername.value = false;

  if (error.value) {
    usernameError.value = null;
    return;
  }

  usernameError.value = data.value?.available ? null : "Ce nom d'utilisateur est déjà pris";
}, 700);

const schema = object({
  username: string()
    .min(3, "Le nom d'utilisateur doit comporter au moins 3 caractères")
    .max(30, "Le nom d'utilisateur ne peut pas dépasser 30 caractères")
    .required('Ce champ est requis')
    .test('not-only-spaces', "Nom d'utilisateur invalide", (value) =>
      value ? value.trim().length > 0 : true
    )
    .test('no-leading-trailing-spaces', 'Ne doit pas commencer ou finir par un espace', (value) =>
      value ? value === value.trim() : true
    ),
  email: string().email('Email invalide').required('Ce champ est requis'),
  password: string().required('Ce champ est requis'),
  passwordConfirmation: string()
    .required('Ce champ est requis')
    .oneOf([yupRef('password')], 'Les mots de passe doivent correspondre')
});

const registerForm = reactive({
  username: '',
  email: '',
  password: '',
  passwordConfirmation: ''
});

watch(
  () => registerForm.username,
  (username) => checkUsernameAvailability(username)
);

async function handleSubmit(event: FormSubmitEvent<InferType<typeof schema>>) {
  if (usernameError.value || checkingUsername.value) {
    return;
  }

  const { error } = await useApiFetch('/users/sign_up', {
    method: 'POST',
    body: {
      user: {
        email: event.data.email,
        username: event.data.username,
        password: event.data.password,
        password_confirmation: event.data.passwordConfirmation
      }
    }
  });

  if (error.value) {
    toast.add({
      title: 'Erreur',
      description:
        (error.value.data as { error?: string } | undefined)?.error ||
        "Erreur lors de l'inscription",
      color: 'error'
    });
    return;
  }

  toast.add({
    title: 'Succès',
    description: 'Votre compte a été créé avec succès.',
    color: 'success'
  });

  await navigateTo(ROUTES.login);
}
</script>

<template>
  <section class="flex min-h-screen flex-col lg:flex-row">
    <div
      class="lg:bg-surface-elevated order-0 w-full p-4 max-lg:mb-12 lg:order-1 lg:overflow-hidden lg:p-8 2xl:p-16"
    >
      <NuxtLink to="/" class="font-title mb-8 block text-xl font-bold lg:hidden">Fandex</NuxtLink>

      <AuthMobilePosters />
      <AuthDesktopPosters />
    </div>

    <div
      class="flex max-w-120 shrink-0 flex-col justify-center p-4 max-lg:mx-auto lg:p-16 xl:max-w-160"
    >
      <NuxtLink to="/" class="font-title hidden w-fit text-xl font-bold lg:block">Fandex</NuxtLink>

      <div class="flex h-full max-w-130 flex-col justify-center">
        <span class="text-secondary-400 mb-3 inline-block text-xs font-bold uppercase">
          Rejoignez la communauté
        </span>
        <h1 class="heading-1 mb-3 font-bold text-pretty">Créez votre espace</h1>
        <h2 class="mb-8 text-gray-300">
          Centralisez vos listes, favoris et ne manquez aucune de vos prochaines découvertes
        </h2>

        <UForm
          :schema="schema"
          :state="registerForm"
          class="flex w-full flex-col gap-8"
          @submit="handleSubmit"
        >
          <UFormField
            label="Nom d'utilisateur"
            name="username"
            class="w-full"
            help="Doit être unique et ne peut pas dépasser 30 caractères."
            :error="usernameError || undefined"
            required
          >
            <UInput
              v-model="registerForm.username"
              type="text"
              placeholder="votre_pseudo"
              class="w-full"
              autocomplete="username"
              :loading="checkingUsername"
              trailing
              :trailing-icon="
                registerForm.username.length && !usernameError && !checkingUsername
                  ? 'material-symbols:check-rounded'
                  : undefined
              "
            />
          </UFormField>

          <UFormField label="Email" name="email" class="w-full" required>
            <UInput
              v-model="registerForm.email"
              type="email"
              placeholder="email@exemple.fr"
              class="w-full"
              autocomplete="email"
            />
          </UFormField>

          <div class="grid grid-cols-1 gap-4 lg:grid-cols-2">
            <FormPasswordInput
              v-model="registerForm.password"
              name="password"
              label="Mot de passe"
              required
              auto-complete="new-password"
            />
            <FormPasswordInput
              v-model="registerForm.passwordConfirmation"
              name="passwordConfirmation"
              label="Confirmation du mot de passe"
              required
              auto-complete="new-password"
            />
          </div>

          <UButton type="submit" class="w-full" trailing-icon="lucide:arrow-right">
            Créer mon compte
          </UButton>
        </UForm>

        <NuxtLink
          :to="ROUTES.login"
          class="link-hover-dotted mx-auto mt-12 mb-4 block w-fit text-sm text-gray-300"
        >
          Déjà un compte ? Se connecter
        </NuxtLink>
      </div>

      <span class="mt-2 inline-flex text-xs text-gray-300">
        &#169; {{ new Date().getFullYear() }} Fandex
      </span>
    </div>
  </section>
</template>
