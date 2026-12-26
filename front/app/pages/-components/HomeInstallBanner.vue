<script setup lang="ts">
import { toast } from '@yusufceng1z/ding-vue';
import { ROUTES } from '~/constants/routeNames';

const { canPromptInstall, isInstalled, promptInstall } = usePwaInstall();

// Read after mounting only, so that the first render matches the server one
const mounted = ref(false);
onMounted(() => {
  mounted.value = true;
});
const showInstallButton = computed(() => mounted.value && canPromptInstall.value);

const platforms = [
  { icon: 'mdi:apple', label: 'iPhone et iPad' },
  { icon: 'mdi:android', label: 'Android' },
  { icon: 'lucide:monitor', label: 'Ordinateur' }
];

async function install() {
  if (await promptInstall()) toast.success('Fandex est installé sur votre appareil');
}
</script>

<template>
  <!-- Pointless once the site is opened from the installed app -->
  <section v-if="!isInstalled" class="app-container mb-24" aria-labelledby="home-install-title">
    <div
      class="border-primary-400/40 relative flex flex-col items-center gap-10 overflow-hidden rounded-3xl border bg-[linear-gradient(105deg,#2e2252_0%,#29234e_52%,#115e59_100%)] p-6 text-white sm:p-10 lg:flex-row lg:justify-between lg:p-12"
    >
      <div
        class="bg-secondary-400/20 pointer-events-none absolute -top-24 -right-24 size-72 rounded-full blur-[4rem]"
      />

      <div class="relative flex max-w-2xl flex-col gap-4 max-lg:items-center max-lg:text-center">
        <p
          class="flex w-fit items-center gap-2 rounded-full bg-white/15 px-3 py-1 text-xs font-bold tracking-wide uppercase"
        >
          <UIcon name="lucide:download" class="size-3.5" aria-hidden="true" />
          Disponible en application
        </p>
        <h2 id="home-install-title" class="heading-2 font-bold text-pretty">
          Installez Fandex sur votre écran d’accueil
        </h2>
        <p class="text-pretty text-white/80">
          Ajoutez Fandex en quelques secondes depuis votre navigateur pour l’ouvrir en un geste, en
          plein écran, comme une vraie application. Gratuit, sans passer par un store.
        </p>

        <ul class="flex flex-wrap gap-2 max-lg:justify-center" aria-label="Appareils compatibles">
          <li
            v-for="platform in platforms"
            :key="platform.label"
            class="flex items-center gap-1.5 rounded-full bg-white/10 px-3 py-1 text-sm"
          >
            <UIcon :name="platform.icon" class="size-4" aria-hidden="true" />
            {{ platform.label }}
          </li>
        </ul>

        <div class="mt-2 flex flex-wrap gap-4 max-lg:justify-center">
          <!-- Only the Chromium browsers offer the one click install -->
          <UButton
            v-if="showInstallButton"
            color="secondary"
            icon="lucide:download"
            @click="install"
          >
            Installer l’application
          </UButton>
          <UButton
            :to="ROUTES.installApp"
            :color="showInstallButton ? 'primary' : 'secondary'"
            :variant="showInstallButton ? 'outline' : 'solid'"
            :class="
              showInstallButton ? 'bg-transparent text-white ring-white/60 hover:bg-white/10' : ''
            "
            trailing-icon="lucide:arrow-right"
          >
            Voir comment l’installer
          </UButton>
        </div>
      </div>

      <InstallScreen
        :screen="{ home: true }"
        device="phone"
        label="Écran d’accueil d’un téléphone avec l’icône Fandex installée"
        class="relative max-sm:hidden"
      />
    </div>
  </section>
</template>
