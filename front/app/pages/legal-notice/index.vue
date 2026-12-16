<script setup lang="ts">
import { LEGAL_INFO } from '~/constants/legal';
import { ROUTES } from '~/constants/routeNames';

useSeoMeta({
  title: 'Fandex - Mentions légales',
  ogTitle: 'Fandex - Mentions légales',
  description:
    'Mentions légales de Fandex : éditeur, hébergement, données personnelles et crédits des sources de données (TMDB, AniList).',
  ogDescription:
    'Mentions légales de Fandex : éditeur, hébergement, données personnelles et crédits des sources de données (TMDB, AniList).'
});

definePageMeta({ path: ROUTES.legalNotice });

const { contactEmail, host, lastUpdate } = LEGAL_INFO;
</script>

<template>
  <div class="app-container max-w-4xl py-12 lg:py-32">
    <h1 class="heading-1 font-title mb-2 font-bold">Mentions légales</h1>
    <p class="mb-12 text-sm text-gray-300">Dernière mise à jour : {{ lastUpdate }}</p>

    <div
      class="flex flex-col gap-10 [&_a]:text-secondary [&_a]:underline [&_a]:underline-offset-2 [&_a:hover]:opacity-80 [&_h2]:heading-4 [&_h2]:mb-4 [&_h2]:font-bold [&_h3]:mt-6 [&_h3]:mb-2 [&_h3]:text-lg [&_h3]:font-bold [&_li]:leading-relaxed [&_p]:leading-relaxed [&_p+p]:mt-3 [&_p+ul]:mt-3 [&_ul]:list-inside [&_ul]:list-disc [&_ul+p]:mt-3"
    >
      <section>
        <h2>Éditeur du site</h2>
        <p>
          Fandex est un site personnel édité par un particulier, à titre non professionnel et sans
          but lucratif.
        </p>
        <p>
          Conformément à l’article 6-III-2 de la loi n° 2004-575 du 21 juin 2004 pour la confiance
          dans l’économie numérique (LCEN), l’éditeur a choisi de préserver son anonymat. Ses
          éléments d’identification ont été communiqués à l’hébergeur mentionné ci-dessous.
        </p>
        <p>
          Contact :
          <a :href="`mailto:${contactEmail}`">{{ contactEmail }}</a>
        </p>
      </section>

      <section>
        <h2>Hébergement</h2>
        <ul>
          <li>Hébergeur : {{ host.name }}</li>
          <li>Adresse : {{ host.address }}</li>
          <li>Téléphone : {{ host.phone }}</li>
          <li>
            Site web :
            <a :href="host.website" target="_blank" rel="noopener noreferrer">{{
              host.website
            }}</a>
          </li>
        </ul>
      </section>

      <section>
        <h2>Sources des données et crédits</h2>
        <p>
          Les informations sur les œuvres (titres, synopsis, affiches, genres, dates de sortie,
          notes…) proviennent de services tiers. Fandex n’est affilié à aucun de ces services.
        </p>

        <h3>The Movie Database (TMDB)</h3>
        <p>
          Les données relatives aux films, séries et animés sont fournies par
          <a href="https://www.themoviedb.org" target="_blank" rel="noopener noreferrer"
            >The Movie Database (TMDB)</a
          >.
        </p>
        <p class="italic">
          This product uses the TMDB API but is not endorsed or certified by TMDB.
        </p>

        <h3>AniList</h3>
        <p>
          Les données relatives aux mangas et manhwas sont fournies par l’API de
          <a href="https://anilist.co" target="_blank" rel="noopener noreferrer">AniList</a>.
          Fandex n’est ni approuvé ni certifié par AniList.
        </p>

        <p>
          Les visuels (affiches, couvertures, images) restent la propriété de leurs ayants droit
          respectifs et sont utilisés à titre informatif.
        </p>
      </section>

      <section>
        <h2>Propriété intellectuelle</h2>
        <p>
          La structure du site, son design, ses textes et son code source sont la propriété de
          l’éditeur, sauf mention contraire. Toute reproduction ou représentation, totale ou
          partielle, sans autorisation préalable est interdite, conformément aux articles L.335-2 et
          suivants du Code de la propriété intellectuelle.
        </p>
        <p>
          Les marques, noms et contenus des œuvres référencées appartiennent à leurs propriétaires
          respectifs.
        </p>
      </section>

      <section>
        <h2>Contenus publiés par les utilisateurs</h2>
        <p>
          Les commentaires et avis publiés sur Fandex relèvent de la seule responsabilité de leurs
          auteurs. L’éditeur se réserve le droit de supprimer tout contenu illicite, injurieux ou
          contraire à l’objet du site. Tout contenu manifestement illicite peut être signalé à
          l’adresse de contact ci-dessus.
        </p>
      </section>

      <section>
        <h2>Données personnelles</h2>
        <p>
          La création d’un compte implique la collecte des données suivantes : adresse e-mail,
          prénom, nom, pseudo et, le cas échéant, avatar. Ces données ainsi que vos listes, favoris,
          progressions, notes et commentaires sont utilisés uniquement pour le fonctionnement du
          service. Elles ne sont ni vendues ni cédées à des tiers.
        </p>
        <p>
          Elles sont conservées tant que votre compte est actif et supprimées à sa clôture.
          Conformément au Règlement général sur la protection des données (RGPD) et à la loi
          « Informatique et Libertés », vous disposez d’un droit d’accès, de rectification,
          d’effacement, de limitation, de portabilité et d’opposition, que vous pouvez exercer en
          écrivant à l’adresse de contact ci-dessus. Vous pouvez également introduire une
          réclamation auprès de la
          <a href="https://www.cnil.fr" target="_blank" rel="noopener noreferrer">CNIL</a>.
        </p>
      </section>

      <section>
        <h2>Cookies et stockage local</h2>
        <p>
          Fandex utilise uniquement des cookies et un stockage local strictement nécessaires au
          fonctionnement du site : maintien de la session de connexion, protection contre les
          attaques CSRF et mémorisation du thème d’affichage (clair ou sombre). Aucun cookie
          publicitaire ou de mesure d’audience n’est déposé.
        </p>
      </section>

      <section>
        <h2>Responsabilité</h2>
        <p>
          L’éditeur s’efforce de fournir des informations exactes et à jour, sans pouvoir en garantir
          l’exhaustivité. Les données issues de services tiers sont fournies telles quelles. Fandex
          ne saurait être tenu responsable du contenu des sites externes vers lesquels il renvoie.
        </p>
      </section>

      <section>
        <h2>Droit applicable</h2>
        <p>
          Les présentes mentions légales sont régies par le droit français. En cas de litige, et à
          défaut de résolution amiable, les tribunaux français seront seuls compétents.
        </p>
      </section>
    </div>
  </div>
</template>

