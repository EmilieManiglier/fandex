import { ROUTES } from '~/constants/routeNames';

// Pages for visitors only: a signed in user would get an API error (e.g. Devise refuses a new sign up)
const GUEST_ONLY_PATHS = [
  ROUTES.login,
  ROUTES.register,
  ROUTES.registerVerification,
  ROUTES.forgotPassword,
  ROUTES.resetPassword
];

export default defineNuxtRouteMiddleware((to) => {
  if (!GUEST_ONLY_PATHS.includes(to.path)) return;

  if (useAuthStore().currentUser) return navigateTo(ROUTES.catalogue);
});
