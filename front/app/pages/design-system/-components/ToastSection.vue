<script setup lang="ts">
import { toast } from '@yusufceng1z/ding-vue';

const showSuccess = () =>
  toast.success('Favoris mis à jour', { description: 'L’œuvre a été ajoutée à vos favoris.' });

const showError = () =>
  toast.error('Impossible d’enregistrer la note', { description: 'Veuillez réessayer.' });

const showLoading = () =>
  toast.promise(new Promise((resolve) => setTimeout(resolve, 2000)), {
    loading: 'Mise à jour du profil…',
    success: 'Profil mis à jour',
    error: 'Impossible de mettre à jour le profil'
  });
</script>

<template>
  <section class="mb-12">
    <h2 class="heading-3 mb-2 font-bold">06. Notifications</h2>
    <h3 class="mb-12 text-sm text-gray-300">
      Toasts affichés en retour d'une action. Les erreurs restent visibles jusqu'à leur fermeture,
      le chargement se transforme en succès ou en erreur.
    </h3>

    <div class="bg-surface-elevated border-border flex flex-wrap gap-8 rounded-lg border p-4">
      <UButton color="secondary" @click="showSuccess">Afficher un toast success</UButton>
      <UButton color="error" @click="showError">Afficher un toast error</UButton>
      <UButton color="neutral" @click="showLoading">Afficher un toast loading</UButton>
    </div>
  </section>
</template>
