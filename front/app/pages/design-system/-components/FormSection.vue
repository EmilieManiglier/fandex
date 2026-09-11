<template>
  <section class="mb-12">
    <h2 class="heading-3 mb-2 font-bold">05. Composants de formulaire</h2>

    <div class="bg-surface-elevated border-border flex flex-wrap gap-6 rounded-lg border p-4">
      <UFormField label="Default input">
        <UInput placeholder="Entrez votre nom" />
      </UFormField>

      <UFormField label="Disabled input">
        <UInput placeholder="Entrez votre prénom" disabled />
      </UFormField>

      <UFormField label="Error input" error="Ce champs est obligatoire">
        <UInput placeholder="Entrez votre email" />
      </UFormField>
    </div>
  </section>
</template>
