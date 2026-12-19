<script setup lang="ts">
import { ROUTES } from '~/constants/routeNames';

const { currentUser } = storeToRefs(useAuthStore());

const defaultLists = [
  { icon: 'lucide:heart', name: 'Favoris', description: 'Vos incontournables' },
  { icon: 'lucide:clock', name: 'À voir', description: 'Pour plus tard' },
  { icon: 'lucide:circle-check', name: 'Vu', description: 'Votre historique' }
];
</script>

<template>
  <section class="bg-[linear-gradient(105deg,#2e2252_0%,#29234e_52%,#115e59_100%)] text-white">
    <div
      class="app-container mx-auto flex max-w-450 flex-col items-center gap-12 py-16 lg:flex-row lg:justify-between"
    >
      <div class="flex max-w-xl flex-col gap-4 max-lg:items-center max-lg:text-center">
        <p class="text-sm font-bold uppercase">
          {{ currentUser ? 'Votre bibliothèque vous attend' : 'Prêt en moins d’une minute' }}
        </p>
        <h2 class="heading-2 font-bold text-pretty">
          {{
            currentUser
              ? 'Ajoutez votre prochaine œuvre à vos listes.'
              : 'Votre bibliothèque vous attend déjà.'
          }}
        </h2>
        <p class="text-pretty text-white/80">
          Dès l’inscription, vos trois listes sont créées. Il ne vous reste qu’à y ajouter votre
          première œuvre.
        </p>

        <div class="mt-2 flex flex-wrap gap-4 max-lg:justify-center">
          <template v-if="currentUser">
            <UButton
              :to="ROUTES.profileLists"
              color="secondary"
              trailing-icon="lucide:arrow-up-right"
            >
              Voir mes listes
            </UButton>
          </template>
          <template v-else>
            <UButton :to="ROUTES.register" color="secondary" trailing-icon="lucide:arrow-up-right">
              Créer mon compte gratuit
            </UButton>
            <UButton
              :to="ROUTES.login"
              variant="outline"
              class="text-white ring-white/60 hover:bg-white/10"
            >
              J’ai déjà un compte
            </UButton>
          </template>
        </div>
      </div>

      <ul class="grid w-full max-w-md grid-cols-1 gap-3 sm:grid-cols-3 lg:grid-cols-1">
        <li
          v-for="list in defaultLists"
          :key="list.name"
          class="flex items-center gap-4 rounded-xl bg-white/10 p-4 backdrop-blur-sm"
        >
          <span class="flex size-10 shrink-0 items-center justify-center rounded-full bg-white/15">
            <UIcon :name="list.icon" class="size-5" aria-hidden="true" />
          </span>
          <div>
            <p class="font-bold">{{ list.name }}</p>
            <p class="text-sm text-white/75">{{ list.description }}</p>
          </div>
        </li>
      </ul>
    </div>
  </section>
</template>
