import { ROUTES } from '~/constants/routeNames';

export default defineNuxtRouteMiddleware((to) => {
  // Only protect /admin/* routes
  if (!to.path.startsWith('/admin')) return;

  const authStore = useAuthStore();

  // Redirect to login if not authenticated
  if (!authStore.currentUser) {
    return navigateTo(ROUTES.login);
  }

  // Redirect to home if not admin
  if (!authStore.currentUser.admin) {
    return navigateTo(ROUTES.home);
  }
});
