import * as Sentry from '@sentry/nuxt';

// Attach the logged-in user to every front-end Sentry event
export default defineNuxtPlugin(() => {
  const { currentUser } = storeToRefs(useAuthStore());

  watch(
    currentUser,
    (user) => Sentry.setUser(user ? { username: user.username, email: user.email } : null),
    { immediate: true }
  );
});
