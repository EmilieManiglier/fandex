import { useAuthStore } from '~/stores/auth';

export default defineNuxtPlugin(async () => {
  const authStore = useAuthStore();

  // Check if the user is already authenticated when the app initializes
  // callOnce ensures this only runs once during SSR, not again on client hydration
  await callOnce(async () => {
    await authStore.getCurrentUser();
  });
});
