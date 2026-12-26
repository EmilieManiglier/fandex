<script setup lang="ts">
import type { InstallScreen } from '~/types/installGuide';

const props = defineProps<{
  screen: InstallScreen;
  device: 'phone' | 'desktop';
  // Read by screen readers in place of the drawing
  label: string;
}>();

const APP_ICON = '/android-chrome-192x192.png';

const isPhone = computed(() => props.device === 'phone');
const dimmed = computed(() =>
  Boolean(props.screen.dialog || props.screen.menu?.placement === 'sheet')
);

// Places the dropdown menus under the bar they come from
const menuPositionClasses = computed(() => {
  const placement = props.screen.menu?.placement;
  if (placement === 'top-left') return 'left-10 top-5 w-44';
  if (placement === 'top-right')
    return isPhone.value ? 'right-1.5 top-14 w-40' : 'right-2 top-16 w-48';
  return 'inset-x-0 bottom-0 rounded-b-none! pb-4';
});

// Other apps of the phone home screen, drawn before the Fandex icon
const HOME_APPS_COUNT = 11;
</script>

<template>
  <div
    role="img"
    :aria-label="label"
    class="bg-surface relative flex shrink-0 flex-col overflow-hidden text-[0.6rem] leading-tight select-none"
    :class="
      isPhone
        ? 'border-border-strong aspect-9/18 w-48 rounded-[1.75rem] border-[5px] shadow-lg'
        : 'border-border aspect-16/10 w-full max-w-sm rounded-lg border shadow-lg'
    "
  >
    <!-- Home screen of the phone -->
    <div
      v-if="screen.home && isPhone"
      class="flex flex-1 flex-col bg-[linear-gradient(160deg,#2e2252_0%,#29234e_50%,#0d3330_100%)] px-3 pt-2 pb-3 text-white"
    >
      <div class="mb-4 flex justify-between px-1 text-[0.55rem]">
        <span>9:41</span>
        <span class="flex gap-1">
          <UIcon name="lucide:wifi" class="size-2.5" />
          <UIcon name="lucide:battery-full" class="size-2.5" />
        </span>
      </div>
      <div class="grid grid-cols-4 gap-x-2 gap-y-3">
        <span
          v-for="index in HOME_APPS_COUNT"
          :key="`home-icon-${index}`"
          class="flex flex-col items-center gap-1"
        >
          <span class="aspect-square w-full rounded-lg bg-white/15" />
          <span class="h-1 w-6 rounded-full bg-white/20" />
        </span>
        <span class="flex flex-col items-center gap-1">
          <span
            class="ring-secondary-400 relative aspect-square w-full rounded-lg ring-2 ring-offset-1 ring-offset-transparent"
          >
            <img :src="APP_ICON" alt="" class="size-full rounded-lg" />
            <span
              class="ring-secondary-400 absolute inset-0 rounded-lg ring-2 motion-safe:animate-ping"
            />
          </span>
          <span class="text-[0.5rem] font-bold">Fandex</span>
        </span>
      </div>
      <div class="mt-auto grid grid-cols-4 gap-2 rounded-2xl bg-white/10 p-2">
        <span
          v-for="index in 4"
          :key="`dock-icon-${index}`"
          class="aspect-square rounded-lg bg-white/15"
        />
      </div>
    </div>

    <!-- Desktop with the app opened in its own window -->
    <div
      v-else-if="screen.home"
      class="relative flex flex-1 flex-col bg-[linear-gradient(160deg,#2e2252_0%,#29234e_50%,#0d3330_100%)] p-3"
    >
      <div class="bg-surface border-border flex flex-1 flex-col overflow-hidden rounded-md border">
        <div class="bg-surface-elevated flex items-center gap-1.5 px-2 py-1">
          <img :src="APP_ICON" alt="" class="size-3 rounded-sm" />
          <span class="font-bold text-gray-100">Fandex</span>
          <span class="ml-auto flex gap-1">
            <span
              v-for="index in 3"
              :key="`window-dot-${index}`"
              class="size-1.5 rounded-full bg-gray-400"
            />
          </span>
        </div>
        <InstallPageSkeleton />
      </div>
      <div class="mx-auto mt-2 flex items-center gap-1.5 rounded-lg bg-white/15 px-2 py-1">
        <span v-for="index in 3" :key="`dock-${index}`" class="size-4 rounded bg-white/25" />
        <span class="ring-secondary-400 relative size-4 rounded ring-2">
          <img :src="APP_ICON" alt="" class="size-full rounded" />
          <span
            class="ring-secondary-400 absolute inset-0 rounded ring-2 motion-safe:animate-ping"
          />
        </span>
        <span v-for="index in 2" :key="`dock-end-${index}`" class="size-4 rounded bg-white/25" />
      </div>
    </div>

    <template v-else>
      <!-- Status bar of the phone, or menu bar of macOS -->
      <div
        v-if="isPhone"
        class="flex justify-between px-4 pt-1.5 pb-1 text-[0.55rem] text-gray-300"
      >
        <span>9:41</span>
        <span class="flex gap-1">
          <UIcon name="lucide:wifi" class="size-2.5" />
          <UIcon name="lucide:battery-full" class="size-2.5" />
        </span>
      </div>
      <div
        v-else-if="screen.menuBar"
        class="bg-surface-light flex items-center gap-1 px-2 py-0.5 text-gray-100"
      >
        <InstallScreenControl
          v-for="item in screen.menuBar"
          :key="item.label"
          :control="item"
          variant="text"
        />
      </div>

      <!-- Tab strip of the computer -->
      <div v-if="!isPhone" class="bg-surface-elevated flex items-end gap-2 px-2 pt-1.5">
        <span class="flex gap-1 pb-1.5">
          <span class="size-1.5 rounded-full bg-[#ff5f57]" />
          <span class="size-1.5 rounded-full bg-[#febc2e]" />
          <span class="size-1.5 rounded-full bg-[#28c840]" />
        </span>
        <span class="bg-surface-light flex items-center gap-1 rounded-t-md px-2 py-1 text-gray-100">
          <img :src="APP_ICON" alt="" class="size-2.5 rounded-sm" />
          Fandex
        </span>
      </div>

      <div
        v-if="screen.addressBar"
        class="bg-surface-light flex items-center gap-1.5 px-2 py-1.5"
        :class="screen.addressBar === 'bottom' ? 'order-last' : ''"
      >
        <template v-if="!isPhone">
          <UIcon name="lucide:arrow-left" class="size-3 text-gray-300" />
          <UIcon name="lucide:arrow-right" class="size-3 text-gray-300" />
          <UIcon name="lucide:rotate-cw" class="size-3 text-gray-300" />
        </template>
        <span
          class="bg-surface flex min-w-0 flex-1 items-center gap-1 rounded-full py-0.5 pr-0.5 pl-2 text-gray-300"
        >
          <UIcon name="lucide:lock" class="size-2.5 shrink-0" />
          <span class="truncate">fandex</span>
          <span class="ml-auto flex items-center gap-1">
            <InstallScreenControl
              v-for="control in screen.addressControls"
              :key="control.label"
              :control="control"
            />
          </span>
        </span>
        <InstallScreenControl
          v-for="control in screen.barControls"
          :key="control.label"
          :control="control"
        />
      </div>

      <InstallPageSkeleton class="flex-1" />

      <div
        v-if="screen.bottomBar"
        class="bg-surface-light order-last flex items-center justify-around px-1 pt-1 pb-2"
      >
        <InstallScreenControl
          v-for="control in screen.bottomBar"
          :key="control.label"
          :control="control"
        />
      </div>

      <div v-if="dimmed" class="absolute inset-0 z-10 bg-black/50" />

      <div
        v-if="screen.menu"
        class="bg-surface-elevated border-border absolute z-20 flex flex-col gap-0.5 rounded-lg border p-1.5 text-gray-100 shadow-xl"
        :class="menuPositionClasses"
      >
        <p v-if="screen.menu.title" class="px-2 pt-1 pb-1.5 font-bold">{{ screen.menu.title }}</p>
        <InstallScreenControl
          v-for="item in screen.menu.items"
          :key="item.label"
          :control="item"
          variant="row"
        />
      </div>

      <!-- Full sheet of Safari on iOS -->
      <div
        v-if="screen.dialog?.variant === 'ios'"
        class="bg-surface-elevated absolute inset-x-0 top-6 bottom-0 z-20 flex flex-col gap-3 rounded-t-2xl p-2 text-gray-100"
      >
        <div class="flex items-center justify-between gap-1">
          <InstallScreenControl
            :control="{ icon: '', label: screen.dialog.cancel }"
            variant="button"
          />
          <span class="truncate font-bold">{{ screen.dialog.title }}</span>
          <InstallScreenControl
            :control="{ icon: '', label: screen.dialog.confirm, highlighted: true }"
            variant="button"
          />
        </div>
        <div class="bg-surface-light flex items-center gap-2 rounded-lg p-2">
          <img :src="APP_ICON" alt="" class="size-7 rounded-md" />
          <span class="font-bold">{{ screen.dialog.description }}</span>
        </div>
        <div
          v-if="screen.dialog.toggle"
          class="bg-surface-light flex items-center justify-between gap-2 rounded-lg p-2"
        >
          <span>{{ screen.dialog.toggle }}</span>
          <span
            class="bg-success flex h-3 w-5 shrink-0 items-center justify-end rounded-full p-0.5"
          >
            <span class="size-2 rounded-full bg-white" />
          </span>
        </div>
      </div>

      <!-- Confirmation of Android and macOS, or popover of the desktop browsers -->
      <div
        v-else-if="screen.dialog"
        class="absolute z-20 flex"
        :class="
          screen.dialog.variant === 'popover'
            ? 'top-14 right-2 w-52'
            : 'inset-0 items-center justify-center p-3'
        "
      >
        <div
          class="bg-surface-elevated border-border flex w-full max-w-48 flex-col gap-2 rounded-xl border p-3 text-gray-100 shadow-xl"
        >
          <p class="text-[0.7rem] font-bold">{{ screen.dialog.title }}</p>
          <div class="flex items-center gap-2">
            <img :src="APP_ICON" alt="" class="size-6 rounded-md" />
            <span class="text-gray-300">{{ screen.dialog.description }}</span>
          </div>
          <div class="flex justify-end gap-1">
            <InstallScreenControl
              :control="{ icon: '', label: screen.dialog.cancel }"
              variant="button"
            />
            <InstallScreenControl
              :control="{ icon: '', label: screen.dialog.confirm, highlighted: true }"
              variant="button"
            />
          </div>
        </div>
      </div>
    </template>
  </div>
</template>
