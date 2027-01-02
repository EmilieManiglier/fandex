<script setup lang="ts">
import type { NuxtError } from '#app';
import { ROUTES } from '~/constants/routeNames';

const props = defineProps<{ error: NuxtError }>();

const isNotFound = computed(() => (props.error.status ?? props.error.statusCode) === 404);

const title = computed(() => (isNotFound.value ? 'Page introuvable' : 'Oups, la bobine a sauté'));

useSeoMeta({
  title: () => `Fandex - ${title.value}`,
  robots: 'noindex'
});

const goTo = (path: string) => clearError({ redirect: path });
</script>

<template>
  <UApp :scroll-body="false">
    <NavigationHeader />

    <main class="min-h-screen pt-[env(safe-area-inset-top)]">
      <section class="app-container relative overflow-x-clip pt-32 pb-24">
        <div
          class="bg-primary-400/20 pointer-events-none absolute top-10 left-1/2 h-96 w-96 -translate-x-1/2 rounded-full blur-[5rem]"
          aria-hidden="true"
        />

        <div class="relative z-1 mx-auto flex max-w-2xl flex-col items-center gap-6 text-center">
          <div class="error-code font-title text-primary font-bold select-none" aria-hidden="true">
            <span class="error-digit">{{ isNotFound ? '4' : '5' }}</span>

            <span class="error-reel-wrapper">
              <svg viewBox="0 0 100 100" class="error-reel">
                <circle cx="50" cy="50" r="46" fill="none" stroke="currentColor" stroke-width="6" />
                <circle cx="50" cy="50" r="8" fill="currentColor" />
                <circle
                  v-for="angle in [0, 72, 144, 216, 288]"
                  :key="angle"
                  cx="50"
                  cy="24"
                  r="11"
                  fill="none"
                  stroke="currentColor"
                  stroke-width="5"
                  :transform="`rotate(${angle} 50 50)`"
                />
              </svg>

              <svg viewBox="0 0 24 80" class="error-film text-secondary">
                <rect x="1" y="0" width="22" height="80" rx="2" fill="currentColor" />
                <rect
                  v-for="row in 7"
                  :key="row"
                  x="4"
                  :y="row * 11 - 7"
                  width="4"
                  height="5"
                  rx="1"
                  class="error-film-hole"
                />
                <rect
                  v-for="row in 7"
                  :key="`right-${row}`"
                  x="16"
                  :y="row * 11 - 7"
                  width="4"
                  height="5"
                  rx="1"
                  class="error-film-hole"
                />
              </svg>
            </span>

            <span class="error-digit error-digit--late">{{ isNotFound ? '4' : '0' }}</span>
          </div>

          <p class="text-secondary text-sm font-bold tracking-wide uppercase">
            Erreur {{ error.status ?? error.statusCode ?? 500 }}
          </p>

          <h1 class="heading-1 font-bold text-balance text-gray-100">{{ title }}</h1>

          <template v-if="isNotFound">
            <p class="text-lg text-pretty text-gray-200">Cette page a été coupée au montage.</p>
            <p class="max-w-lg text-pretty text-gray-300">
              Le lien est peut-être cassé, ou l’œuvre a changé d’adresse. Pas de panique, le reste
              de votre bibliothèque est bien là.
            </p>
          </template>

          <p v-else class="max-w-lg text-pretty text-gray-300">
            Un imprévu technique vient d’interrompre la séance. Réessayez dans quelques instants,
            l’équipe projection est sur le coup.
          </p>

          <div class="flex flex-wrap items-center justify-center gap-4">
            <UButton icon="lucide:house" @click="goTo(ROUTES.home)">Retour à l’accueil</UButton>
            <UButton color="neutral" icon="lucide:clapperboard" @click="goTo(ROUTES.catalogue)">
              Explorer le catalogue
            </UButton>
          </div>
        </div>
      </section>
    </main>

    <NavigationFooter />
  </UApp>
</template>

<style scoped>
.error-code {
  display: flex;
  align-items: center;
  gap: 0.75rem;
  font-size: 4.5rem;
  line-height: 1;
}

.error-reel-wrapper {
  position: relative;
  display: inline-flex;
  flex-shrink: 0;
  width: 4rem;
  height: 4rem;
}

@media (width >= 640px) {
  .error-code {
    gap: 1rem;
    font-size: 6rem;
  }

  .error-reel-wrapper {
    width: 5.25rem;
    height: 5.25rem;
  }
}

.error-reel {
  width: 100%;
  height: 100%;
  color: var(--color-primary-500);
  animation: reel-spin 4s cubic-bezier(0.6, 0, 0.4, 1) infinite;
}

.error-film {
  position: absolute;
  top: 80%;
  right: 8%;
  width: 0.5rem;
  height: 1.75rem;
  transform-origin: top center;
  animation: film-sway 4s ease-in-out infinite;
}

.error-film-hole {
  fill: var(--color-surface);
}

.error-digit {
  display: inline-block;
  animation: digit-float 3s ease-in-out infinite;
}

.error-digit--late {
  animation-delay: -1.5s;
}

@keyframes reel-spin {
  0% {
    transform: rotate(0deg);
  }
  75% {
    transform: rotate(375deg);
  }
  85% {
    transform: rotate(355deg);
  }
  100% {
    transform: rotate(360deg);
  }
}

@keyframes film-sway {
  0%,
  100% {
    transform: rotate(-5deg);
  }
  50% {
    transform: rotate(6deg);
  }
}

@keyframes digit-float {
  0%,
  100% {
    transform: translateY(0);
  }
  50% {
    transform: translateY(-0.04em);
  }
}

@media (prefers-reduced-motion: reduce) {
  .error-reel,
  .error-film,
  .error-digit {
    animation: none;
  }
}
</style>
