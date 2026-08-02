import { ROUTES } from '~/constants/routeNames';

export default defineNuxtRouteMiddleware((to) => {
  // Restrict all profile pages to authenticated users.
  if (!to.path.startsWith(ROUTES.profileIndex)) return;

  const authStore = useAuthStore();

  if (!authStore.currentUser) {
    return navigateTo(ROUTES.login);
  }
});
