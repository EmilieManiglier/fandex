<script setup lang="ts">
import { toast } from '@yusufceng1z/ding-vue';
import type { User } from '~/types/user';

// Code sent by email on sign up, or to the new email chosen on the profile.
// A visitor gives their email, while the API finds a signed in user by their session
const props = defineProps<{
  email?: string;
  submitLabel: string;
  autofocus?: boolean;
  // When the last code was sent, if known: otherwise it has just been sent
  sentAt?: string;
}>();

const emit = defineEmits<{
  confirmed: [user: User];
  resent: [];
}>();

const CODE_LENGTH = 6;
// Matches the delay of the API between two codes
const RESEND_DELAY_SECONDS = 60;

const apiFetch = useApiFetchRaw();
const userParams = () => (props.email ? { email: props.email } : {});

const code = ref<(number | undefined)[]>([]);
const submitError = ref('');
const isSubmitting = ref(false);

const codeValue = computed(() => code.value.filter((digit) => digit !== undefined).join(''));

async function handleSubmit() {
  if (codeValue.value.length !== CODE_LENGTH || isSubmitting.value) return;

  submitError.value = '';
  isSubmitting.value = true;

  try {
    const user = await apiFetch<User>('/users/confirmation', {
      method: 'PUT',
      body: { user: { ...userParams(), confirmation_code: codeValue.value } }
    });
    emit('confirmed', user);
  } catch (error) {
    const { statusCode, data } = error as { statusCode?: number; data?: { errors?: string[] } };
    submitError.value =
      statusCode === 429
        ? 'Trop de tentatives. Veuillez réessayer plus tard.'
        : (data?.errors?.[0] ?? 'Une erreur est survenue. Veuillez réessayer.');
    code.value = [];
  } finally {
    isSubmitting.value = false;
  }
}

// The user waits for the delay since the last code before asking for another one
const resendCountdown = ref(RESEND_DELAY_SECONDS);
const isResending = ref(false);
let countdownTimer: ReturnType<typeof setInterval> | undefined;

function secondsSinceSent() {
  const sentAt = props.sentAt ? Date.parse(props.sentAt) : Number.NaN;
  return Number.isNaN(sentAt) ? 0 : Math.max(0, Math.floor((Date.now() - sentAt) / 1000));
}

function startCountdown(elapsedSeconds = 0) {
  resendCountdown.value = RESEND_DELAY_SECONDS - elapsedSeconds;
  clearInterval(countdownTimer);
  if (resendCountdown.value <= 0) return;

  countdownTimer = setInterval(() => {
    resendCountdown.value -= 1;
    if (resendCountdown.value <= 0) clearInterval(countdownTimer);
  }, 1000);
}

// Client only: the elapsed time would differ between the server and the client rendering
onMounted(() => startCountdown(secondsSinceSent()));
onBeforeUnmount(() => clearInterval(countdownTimer));

async function handleResend() {
  isResending.value = true;

  try {
    await apiFetch('/users/confirmation', { method: 'POST', body: { user: userParams() } });
    submitError.value = '';
    code.value = [];
    toast.success('Code envoyé', { description: 'Un nouveau code vous a été envoyé par email.' });
    startCountdown();
    emit('resent');
  } catch (error) {
    toast.error(
      (error as { statusCode?: number }).statusCode === 429
        ? 'Trop de demandes. Veuillez réessayer plus tard.'
        : "Le code n'a pas pu être envoyé. Veuillez réessayer."
    );
  } finally {
    isResending.value = false;
  }
}
</script>

<template>
  <div class="flex flex-col gap-6">
    <form class="flex w-full flex-col gap-6" @submit.prevent="handleSubmit">
      <span v-if="submitError" class="text-error text-pretty-center text-sm" role="alert">
        {{ submitError }}
      </span>

      <UFormField label="Code de vérification" name="confirmation_code" class="w-full">
        <UPinInput
          v-model="code"
          type="number"
          otp
          :length="CODE_LENGTH"
          :autofocus="autofocus"
          size="xl"
          :disabled="isSubmitting"
          :highlight="!!submitError"
          :color="submitError ? 'error' : 'primary'"
          @complete="handleSubmit"
        />
      </UFormField>

      <UButton
        type="submit"
        class="w-full justify-center"
        trailing-icon="lucide:arrow-right"
        :loading="isSubmitting"
        :disabled="codeValue.length !== CODE_LENGTH"
      >
        {{ submitLabel }}
      </UButton>
    </form>

    <div class="flex flex-col items-center gap-2 text-sm text-gray-300">
      <span>Vous n'avez rien reçu ? Pensez à vérifier vos spams.</span>
      <UButton
        variant="ghost"
        :loading="isResending"
        :disabled="resendCountdown > 0"
        @click="handleResend"
      >
        {{
          resendCountdown > 0 ? `Renvoyer un code dans ${resendCountdown} s` : 'Renvoyer un code'
        }}
      </UButton>
    </div>
  </div>
</template>
