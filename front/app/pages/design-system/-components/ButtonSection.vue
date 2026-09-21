<template>
  <section class="mb-12">
    <h2 class="heading-3 mb-2 font-bold">03. Boutons</h2>
    <h3 class="mb-12 text-sm text-gray-300">
      Différents styles de boutons utilisés dans l'interface.
    </h3>

    <div class="bg-surface-elevated border-border flex flex-wrap gap-8 rounded-lg border p-4">
      <div class="flex flex-col gap-4">
        <UButton class="w-full">Primary . Default</UButton>
        <UButton disabled>Primary . Disabled</UButton>
      </div>

      <div class="flex flex-col gap-4">
        <UButton color="secondary" class="w-full">Secondary . Default</UButton>
        <UButton color="secondary" disabled>Secondary . Disabled</UButton>
      </div>

      <div class="flex flex-col gap-4">
        <UButton color="error" class="w-full">Error . Default</UButton>
        <UButton color="error" disabled>Error . Disabled</UButton>
      </div>

      <div class="flex flex-col gap-4">
        <UButton color="neutral" class="w-full">Neutral . Default</UButton>
        <UButton color="neutral" disabled>Neutral . Disabled</UButton>
      </div>

      <div class="flex flex-col gap-4">
        <UButton color="neutral" variant="ghost" class="w-full">Neutral . Ghost</UButton>
        <UButton color="neutral" variant="ghost" disabled>Neutral . Disabled</UButton>
      </div>
    </div>
  </section>
</template>
