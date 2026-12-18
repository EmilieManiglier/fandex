import { ROUTES } from '~/constants/routeNames';

// Email waiting for its confirmation code, between the sign up (or a sign in refused) and the code check.
// Kept in a short lived cookie rather than in the URL, so that the email does not end up in logs or analytics
export const usePendingConfirmationEmail = () =>
  useCookie<string | null>('fandex_pending_confirmation_email', {
    maxAge: 60 * 60,
    sameSite: 'strict',
    secure: !import.meta.dev,
    default: () => null
  });

// A sign in is refused until the email is confirmed: the user is sent to the code check, with a fresh code
export const redirectToConfirmation = async (email: string) => {
  usePendingConfirmationEmail().value = email;

  try {
    // The API answers the same way whatever the email
    await useApiFetchRaw()('/users/confirmation', { method: 'POST', body: { user: { email } } });
  } catch {
    // The code check page lets the user ask for a new code
  }

  return navigateTo(ROUTES.registerVerification);
};
