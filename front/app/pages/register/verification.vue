<script setup lang="ts">
import { toast } from '@yusufceng1z/ding-vue';
import { ROUTES } from '~/constants/routeNames';
import type { User } from '~/types/user';

useSeoMeta({
  title: 'Fandex - Vérification de votre email',
  ogTitle: 'Fandex - Vérification de votre email',
  description: 'Saisissez le code reçu par email pour activer votre compte Fandex.',
  ogDescription: 'Saisissez le code reçu par email pour activer votre compte Fandex.'
});

definePageMeta({
  path: ROUTES.registerVerification,
  layout: 'auth',
  hidePosters: true,
  // Only reachable after a sign up, or a sign in refused because the email is not confirmed
  middleware: () => {
    if (!usePendingConfirmationEmail().value) return navigateTo(ROUTES.login);
  }
});

const pendingEmail = usePendingConfirmationEmail();
const email = pendingEmail.value ?? '';

// The API signs the user in once their email is confirmed
async function handleConfirmed(user: User) {
  pendingEmail.value = null;
  useAuthStore().setCurrentUser(user);
  trackEvent('signup-completed');
  toast.success('Succès', { description: 'Votre adresse email est confirmée.' });
  await navigateTo(ROUTES.registerContent);
}
</script>

<template>
  <div>
    <span class="text-secondary-400 mb-3 inline-block text-xs font-bold uppercase">
      Étape 2 sur 3
    </span>
    <h1 class="heading-1 mb-3 font-bold text-pretty">Vérifiez votre email</h1>
    <h2 class="mb-3 text-gray-300">
      Saisissez le code à 6 chiffres envoyé à <strong>{{ email }}</strong>.
    </h2>
    <!-- The sign up answers the same way for a registered email: its owner gets a sign in email instead -->
    <p class="mb-8 text-sm text-gray-300">
      Si un compte existe déjà avec cette adresse, vous recevrez à la place un email pour vous
      connecter.
    </p>

    <FormConfirmationCode
      :email="email"
      submit-label="Vérifier mon email"
      @confirmed="handleConfirmed"
    />

    <UButton :to="ROUTES.login" class="mx-auto my-6 flex w-fit" variant="ghost" color="neutral">
      Retour à la connexion
    </UButton>
  </div>
</template>
