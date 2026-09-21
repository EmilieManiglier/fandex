<script lang="ts" setup>
const COLORS = {
  gray: {
    100: 'var(--color-gray-100)',
    200: 'var(--color-gray-200)',
    300: 'var(--color-gray-300)',
    400: 'var(--color-gray-400)',
    500: 'var(--color-gray-500)',
    600: 'var(--color-gray-600)',
    700: 'var(--color-gray-700)',
    800: 'var(--color-gray-800)',
    900: 'var(--color-gray-900)'
  },
  primary: {
    300: 'var(--color-primary-300)',
    400: 'var(--color-primary-400)',
    500: 'var(--color-primary-500)',
    600: 'var(--color-primary-600)',
    700: 'var(--color-primary-700)'
  },
  secondary: {
    300: 'var(--color-secondary-300)',
    400: 'var(--color-secondary-400)',
    500: 'var(--color-secondary-500)',
    600: 'var(--color-secondary-600)',
    700: 'var(--color-secondary-700)'
  },
  accent: {
    error: 'var(--color-error)',
    warning: 'var(--color-warning)',
    success: 'var(--color-success)',
    info: 'var(--color-info)'
  }
};
</script>

<template>
  <section class="mb-12">
    <h2 class="heading-3 mb-2 font-bold">01. Couleurs</h2>
    <h3 class="mb-8 text-sm text-gray-300">
      Palette chromatique contrastée optimisée pour la lisibilité et l'immersion.
    </h3>

    <div class="grid grid-cols-1 gap-8 lg:grid-cols-12">
      <div class="bg-surface-elevated border-border rounded-lg border p-4 md:p-6 lg:col-span-12">
        <p class="mb-4 font-bold">NEUTRES (gris de base)</p>

        <div class="flex flex-wrap gap-4">
          <div v-for="(color, variant) in COLORS.gray" :key="`gray-${variant}`">
            <div
              :style="{ backgroundColor: color }"
              class="border-border h-16 w-27.5 rounded border"
            />
            <span class="text-sm">{{ `Gray ${variant}` }}</span>
          </div>
        </div>
      </div>

      <div class="bg-surface-elevated border-border rounded-lg border p-4 md:p-6 lg:col-span-6">
        <p class="mb-4 font-bold">PRIMAIRE (Indigo-Violet)</p>

        <div class="flex flex-wrap gap-4">
          <div v-for="(color, variant) in COLORS.primary" :key="`primary-${variant}`">
            <div
              :style="{ backgroundColor: color }"
              class="border-border h-16 w-27.5 rounded border"
            />
            <span class="text-sm">{{ `Primary ${variant}` }}</span>
          </div>
        </div>
      </div>

      <div class="bg-surface-elevated border-border rounded-lg border p-4 md:p-6 lg:col-span-6">
        <p class="mb-4 font-bold">SECONDAIRE (Teal-Cyan)</p>

        <div class="flex flex-wrap gap-4">
          <div v-for="(color, variant) in COLORS.secondary" :key="`secondary-${variant}`">
            <div
              :style="{ backgroundColor: color }"
              class="border-border h-16 w-27.5 rounded border"
            />
            <span class="text-sm">{{ `Secondary ${variant}` }}</span>
          </div>
        </div>
      </div>

      <div class="bg-surface-elevated border-border rounded-lg border p-4 md:p-6 lg:col-span-12">
        <p class="mb-4 font-bold">COULEURS SEMANTIQUES (Base & Muted Background)</p>

        <div class="grid grid-cols-1 gap-4 sm:grid-cols-2 md:grid-cols-4">
          <div v-for="(color, variant) in COLORS.accent" :key="`accent-${variant}`">
            <div class="flex gap-2">
              <div :style="{ backgroundColor: color }" class="h-10 w-10 rounded" />
              <div class="flex items-center gap-2">
                <div
                  class="h-10 w-10 rounded border"
                  :class="{
                    'border-success bg-success/10': variant === 'success',
                    'border-warning bg-warning/10': variant === 'warning',
                    'border-error bg-error/10': variant === 'error',
                    'border-info bg-info/10': variant === 'info'
                  }"
                />
                <span class="text-sm capitalize">{{ variant }}</span>
              </div>
            </div>
          </div>
        </div>
      </div>
    </div>
  </section>
</template>
