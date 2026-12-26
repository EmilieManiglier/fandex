<script setup lang="ts">
import { toast } from '@yusufceng1z/ding-vue';
import { installDeviceTabs, installGuides } from '~/constants/installGuides';
import { ROUTES } from '~/constants/routeNames';
import {
  installBrowsers,
  installDevices,
  type InstallBrowser,
  type InstallDevice
} from '~/types/installGuide';

const SEO_TITLE = 'Fandex - Installer l’application';
const SEO_DESCRIPTION =
  'Installez Fandex sur votre iPhone, votre téléphone Android ou votre ordinateur en quelques secondes, sans passer par un store : le tutoriel pas à pas pour chaque navigateur.';

useSeoMeta({
  title: SEO_TITLE,
  ogTitle: SEO_TITLE,
  description: SEO_DESCRIPTION,
  ogDescription: SEO_DESCRIPTION
});

definePageMeta({ path: ROUTES.installApp });

const benefits = [
  {
    icon: 'lucide:smartphone',
    title: 'Une icône sur votre écran',
    description: 'Ouvrez Fandex en un geste, comme n’importe quelle application.'
  },
  {
    icon: 'lucide:maximize',
    title: 'En plein écran',
    description: 'Sans barre d’adresse ni onglets : seulement votre bibliothèque.'
  },
  {
    icon: 'lucide:refresh-cw',
    title: 'Toujours à jour',
    description: 'Aucun store, aucun téléchargement : les nouveautés arrivent toutes seules.'
  }
];

const { canPromptInstall, isStandalone, justInstalled, promptInstall } = usePwaInstall();

const userAgent = useState('install-user-agent', () =>
  import.meta.server ? (useRequestHeader('user-agent') ?? '') : navigator.userAgent
);
const initialPlatform = detectInstallPlatform(userAgent.value);
const device = ref<InstallDevice>(initialPlatform.device);
const browser = ref<InstallBrowser>(initialPlatform.browser);

const browserTabs = computed(() =>
  installGuides
    .filter((guide) => guide.device === device.value)
    .map((guide) => ({ value: guide.browser, label: guide.label, icon: guide.icon }))
);

const guide = computed(
  () =>
    installGuides.find((item) => item.device === device.value && item.browser === browser.value) ??
    installGuides.find((item) => item.device === device.value)
);

const screenDevice = computed(() =>
  device.value === installDevices.DESKTOP ? 'desktop' : 'phone'
);

function selectDevice(value: string | number) {
  device.value = value as InstallDevice;
  browser.value = browserTabs.value[0]?.value ?? installBrowsers.CHROME;
}

function selectBrowser(value: string | number) {
  browser.value = value as InstallBrowser;
}

// Only the touch screen tells an iPad from a Mac, which the server cannot know
onMounted(() => {
  const platform = detectInstallPlatform(navigator.userAgent, navigator.maxTouchPoints);
  device.value = platform.device;
  browser.value = platform.browser;
});

async function install() {
  if (await promptInstall()) toast.success('Fandex est installé sur votre appareil');
}
</script>

<template>
  <section class="app-container pt-32 pb-24">
    <div class="mb-12 max-w-3xl">
      <p class="text-secondary mb-3 text-sm font-bold uppercase">Application</p>
      <h1 class="heading-1 mb-4 font-bold text-pretty">Installez Fandex sur votre appareil</h1>
      <p class="text-pretty text-gray-300">
        Fandex est une application web progressive (PWA) : elle s’installe directement depuis votre
        navigateur, en quelques secondes, sur votre téléphone, votre tablette ou votre ordinateur.
      </p>

      <ClientOnly>
        <p
          v-if="isStandalone || justInstalled"
          role="status"
          class="border-secondary-400/40 bg-secondary-400/10 mt-6 flex items-center gap-3 rounded-xl border p-4 text-sm"
        >
          <UIcon
            name="lucide:circle-check"
            class="text-secondary size-5 shrink-0"
            aria-hidden="true"
          />
          {{
            isStandalone
              ? 'Vous utilisez déjà l’application Fandex. Bonne lecture et bon visionnage !'
              : 'Fandex est installé : retrouvez-le sur votre écran d’accueil ou parmi vos applications.'
          }}
        </p>
        <div v-else-if="canPromptInstall" class="mt-6 flex flex-wrap items-center gap-4">
          <UButton icon="lucide:download" size="xl" @click="install">
            Installer Fandex maintenant
          </UButton>
          <span class="text-sm text-gray-300"
            >Votre navigateur permet l’installation en un clic.</span
          >
        </div>
      </ClientOnly>
    </div>

    <ul class="mb-16 grid gap-4 md:grid-cols-3">
      <li
        v-for="benefit in benefits"
        :key="benefit.title"
        class="bg-surface-elevated border-border flex items-start gap-4 rounded-2xl border p-5"
      >
        <span
          class="bg-primary-400/15 text-primary flex size-10 shrink-0 items-center justify-center rounded-full"
        >
          <UIcon :name="benefit.icon" class="size-5" aria-hidden="true" />
        </span>
        <div>
          <p class="font-bold">{{ benefit.title }}</p>
          <p class="text-sm text-gray-300">{{ benefit.description }}</p>
        </div>
      </li>
    </ul>

    <h2 class="heading-3 mb-2 font-bold">Le tutoriel pas à pas</h2>
    <p class="mb-6 text-gray-300">
      Choisissez votre appareil et votre navigateur. Nous avons présélectionné celui que vous
      utilisez en ce moment.
    </p>

    <div class="mb-8 flex flex-col gap-4">
      <UTabs
        :model-value="device"
        :items="installDeviceTabs"
        :content="false"
        size="lg"
        class="w-full max-w-xl"
        :ui="{ trigger: 'px-2 sm:px-3', label: 'whitespace-normal text-center leading-tight' }"
        aria-label="Appareil"
        @update:model-value="selectDevice"
      />
      <UTabs
        v-if="browserTabs.length > 1"
        :model-value="browser"
        :items="browserTabs"
        :content="false"
        variant="link"
        class="w-full max-w-2xl"
        aria-label="Navigateur"
        @update:model-value="selectBrowser"
      />
    </div>

    <template v-if="guide">
      <p
        v-if="guide.unsupported"
        class="border-warning/40 bg-warning-hover flex max-w-3xl items-start gap-3 rounded-xl border p-5 text-pretty"
      >
        <UIcon name="lucide:info" class="text-warning mt-0.5 size-5 shrink-0" aria-hidden="true" />
        {{ guide.unsupported }}
      </p>

      <ol
        v-else
        class="grid gap-6"
        :class="
          screenDevice === 'phone'
            ? 'sm:grid-cols-2 xl:grid-cols-4'
            : 'md:grid-cols-2 xl:grid-cols-3'
        "
      >
        <li
          v-for="(step, index) in guide.steps"
          :key="`${guide.device}-${guide.browser}-${step.title}`"
          class="bg-surface-elevated border-border flex flex-col gap-5 rounded-2xl border p-5"
        >
          <div class="flex items-start gap-3">
            <span
              class="bg-primary-strong flex size-8 shrink-0 items-center justify-center rounded-full font-bold text-white"
              aria-hidden="true"
            >
              {{ index + 1 }}
            </span>
            <div>
              <h3 class="font-bold text-pretty">
                <span class="sr-only">Étape {{ index + 1 }} : </span>{{ step.title }}
              </h3>
              <p class="mt-1 text-sm text-pretty text-gray-300">{{ step.description }}</p>
            </div>
          </div>

          <div class="mt-auto flex justify-center">
            <InstallScreen
              :screen="step.screen"
              :device="screenDevice"
              :label="`Écran simplifié de l’étape ${index + 1} : ${step.title}`"
            />
          </div>
        </li>
      </ol>

      <p
        v-if="guide.note"
        class="border-border mt-6 flex max-w-3xl items-start gap-3 rounded-xl border p-4 text-sm text-pretty text-gray-300"
      >
        <UIcon
          name="lucide:lightbulb"
          class="text-secondary mt-0.5 size-4 shrink-0"
          aria-hidden="true"
        />
        {{ guide.note }}
      </p>
    </template>

    <div class="mt-16 max-w-3xl">
      <h2 class="heading-4 mb-2 font-bold">Et pour la désinstaller ?</h2>
      <p class="text-pretty text-gray-300">
        Supprimez l’icône Fandex comme n’importe quelle application : appui long sur l’icône sur
        téléphone, ou clic droit puis « Désinstaller » sur ordinateur. Votre compte et vos listes
        sont conservés et restent accessibles depuis le site.
      </p>
    </div>
  </section>
</template>
