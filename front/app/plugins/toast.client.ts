import { toast } from '@yusufceng1z/ding-vue';

// The toast library has no global duration setting (5 seconds by default): success toasts close after 3 seconds,
// unless a call gives its own duration. Errors still stay until dismissed.
// Relies on `toast.success` being a plain function without `this`, checked with @yusufceng1z/ding 0.0.10:
// check it again when upgrading the library.
const SUCCESS_DURATION = 3000;

export default defineNuxtPlugin(() => {
  const showSuccess = toast.success;

  toast.success = (title, options) =>
    showSuccess(title, { duration: SUCCESS_DURATION, ...options });
});
