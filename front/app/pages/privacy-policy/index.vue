<script setup lang="ts">
import { LEGAL_INFO } from '~/constants/legal';
import { ROUTES } from '~/constants/routeNames';

useSeoMeta({
  title: 'Fandex - Politique de confidentialité',
  ogTitle: 'Fandex - Politique de confidentialité',
  description:
    'Politique de confidentialité de Fandex : données collectées, finalités, durées de conservation, sous-traitants et exercice de vos droits.',
  ogDescription:
    'Politique de confidentialité de Fandex : données collectées, finalités, durées de conservation, sous-traitants et exercice de vos droits.'
});

definePageMeta({ path: ROUTES.privacyPolicy });

const { contactEmail, host, privacyPolicyLastUpdate } = LEGAL_INFO;
</script>

<template>
  <LegalPage title="Politique de confidentialité" :last-update="privacyPolicyLastUpdate">
    <section>
      <p>
        Cette politique explique quelles données personnelles Fandex collecte, pourquoi, combien de
        temps elles sont conservées et comment exercer vos droits, conformément au Règlement général
        sur la protection des données (RGPD) et à la loi « Informatique et Libertés ».
      </p>
    </section>

    <section>
      <h2>Responsable du traitement</h2>
      <p>
        Les données sont traitées par l’éditeur de Fandex, particulier agissant à titre non
        professionnel (voir les <NuxtLink :to="ROUTES.legalNotice">mentions légales</NuxtLink>).
        Pour toute question relative à vos données :
        <a :href="`mailto:${contactEmail}`">{{ contactEmail }}</a>.
      </p>
    </section>

    <section>
      <h2>Données collectées</h2>

      <h3>Données de compte</h3>
      <ul>
        <li>
          adresse e-mail et mot de passe (stocké uniquement sous forme chiffrée irréversible) ;
        </li>
        <li>pseudo, prénom, nom et, si vous en ajoutez un, avatar ;</li>
        <li>
          préférences d’affichage (contenus masqués, affichage de votre nom réel) et acceptation des
          conditions d’utilisation (version et date).
        </li>
      </ul>

      <h3>Données d’utilisation du service</h3>
      <p>
        Vos listes, favoris, progressions, notes et commentaires, que vous renseignez vous-même.
      </p>

      <h3>Données techniques</h3>
      <ul>
        <li>adresse IP et date de vos deux dernières connexions, ainsi que leur nombre ;</li>
        <li>
          adresse IP lors des tentatives d’inscription et de réinitialisation de mot de passe, pour
          limiter les abus ;
        </li>
        <li>
          en cas d’erreur technique : adresse IP, identifiant de compte, navigateur et page
          concernée, afin de corriger le problème.
        </li>
      </ul>

      <h3>Échanges par e-mail</h3>
      <p>
        Si vous nous contactez, nous conservons votre adresse e-mail et le contenu de votre message
        le temps de traiter votre demande.
      </p>
    </section>

    <section>
      <h2>Finalités et bases légales</h2>
      <ul>
        <li>
          <strong>Fournir le service</strong> (création et gestion du compte, listes, suivi,
          commentaires) : exécution des conditions d’utilisation que vous avez acceptées.
        </li>
        <li>
          <strong>Envoyer les e-mails liés au compte</strong> (réinitialisation du mot de passe,
          notifications de service) : exécution des conditions d’utilisation.
        </li>
        <li>
          <strong>Envoyer une lettre d’information</strong>, si elle est proposée : uniquement avec
          votre consentement, que vous pouvez retirer à tout moment via le lien de désinscription
          présent dans chaque envoi.
        </li>
        <li>
          <strong>Sécuriser le site et prévenir les abus</strong> (limitation des tentatives, suivi
          des connexions) : intérêt légitime de l’éditeur.
        </li>
        <li>
          <strong>Détecter et corriger les erreurs techniques</strong> : intérêt légitime de
          l’éditeur.
        </li>
        <li>
          <strong>Répondre à vos demandes de contact</strong> : intérêt légitime de l’éditeur.
        </li>
      </ul>
      <p>
        Vos données ne sont ni vendues, ni cédées, ni utilisées à des fins publicitaires. Aucun
        suivi de l’ouverture ou des clics n’est effectué dans les e-mails envoyés.
      </p>
    </section>

    <section>
      <h2>Ce qui est visible par les autres utilisateurs</h2>
      <p>
        Votre pseudo, votre avatar et vos commentaires sont visibles par les autres utilisateurs.
        Vos prénom et nom ne sont affichés que si vous activez l’option correspondante dans votre
        profil. Votre adresse e-mail n’est jamais affichée.
      </p>
    </section>

    <section>
      <h2>Destinataires et sous-traitants</h2>
      <p>
        Les données sont accessibles uniquement à l’éditeur. Les prestataires suivants les traitent
        pour son compte, dans la limite de ce qui est nécessaire à leur mission :
      </p>
      <ul>
        <li>{{ host.name }} (France) : hébergement du site et de la base de données ;</li>
        <li>Cloudflare, Inc. : stockage des images envoyées, dont les avatars ;</li>
        <li>Mailjet SAS (France, groupe Sinch) : envoi des e-mails ;</li>
        <li>Functional Software, Inc. (Sentry) : détection des erreurs techniques.</li>
      </ul>
      <p>
        Certains de ces prestataires sont établis aux États-Unis. Les éventuels transferts de
        données hors de l’Union européenne sont encadrés par le cadre de protection des données
        UE–États-Unis (Data Privacy Framework) ou par les clauses contractuelles types de la
        Commission européenne.
      </p>
      <p>
        Les affiches et visuels des œuvres sont chargés directement depuis les serveurs de
        <a
          href="https://www.themoviedb.org/privacy-policy"
          target="_blank"
          rel="noopener noreferrer"
          >TMDB</a
        >
        et d’<a href="https://anilist.co/terms" target="_blank" rel="noopener noreferrer">AniList</a
        >, qui reçoivent à cette occasion votre adresse IP, comme pour tout site web consulté.
        Aucune donnée de votre compte ne leur est transmise.
      </p>
    </section>

    <section>
      <h2>Durées de conservation</h2>
      <ul>
        <li>
          données de compte et d’utilisation : tant que votre compte est actif, puis supprimées à sa
          clôture, y compris vos listes, notes et commentaires ;
        </li>
        <li>adresses IP utilisées pour limiter les abus : une heure au maximum ;</li>
        <li>rapports d’erreurs techniques : 90 jours au maximum ;</li>
        <li>lien de réinitialisation du mot de passe : valable six heures ;</li>
        <li>demandes de contact : le temps de les traiter, puis un an au maximum.</li>
      </ul>
    </section>

    <section>
      <h2>Cookies et stockage local</h2>
      <p>
        Fandex utilise uniquement des cookies et un stockage local strictement nécessaires au
        fonctionnement du site : maintien de la session de connexion, protection contre les attaques
        CSRF et mémorisation du thème d’affichage (clair ou sombre). Ils ne nécessitent pas votre
        consentement. Aucun cookie publicitaire ou de mesure d’audience n’est déposé.
      </p>
    </section>

    <section>
      <h2>Sécurité</h2>
      <p>
        Les échanges avec le site sont chiffrés (HTTPS), les mots de passe ne sont jamais stockés en
        clair et le nombre de tentatives sur les actions sensibles est limité.
      </p>
    </section>

    <section>
      <h2>Vos droits</h2>
      <p>Vous disposez des droits suivants sur vos données :</p>
      <ul>
        <li>accès et copie de vos données ;</li>
        <li>rectification, directement depuis votre profil ou sur demande ;</li>
        <li>effacement, notamment par la suppression de votre compte ;</li>
        <li>portabilité, dans un format structuré et lisible par machine ;</li>
        <li>
          opposition aux traitements fondés sur l’intérêt légitime et limitation du traitement ;
        </li>
        <li>retrait de votre consentement à tout moment, pour la lettre d’information ;</li>
        <li>définition de directives sur le sort de vos données après votre décès.</li>
      </ul>
      <p>
        Pour les exercer, écrivez à
        <a :href="`mailto:${contactEmail}`">{{ contactEmail }}</a> depuis l’adresse associée à votre
        compte. Une réponse vous sera apportée dans un délai d’un mois.
      </p>
      <p>
        Si vous estimez que vos droits ne sont pas respectés, vous pouvez introduire une réclamation
        auprès de la
        <a href="https://www.cnil.fr/fr/plaintes" target="_blank" rel="noopener noreferrer">CNIL</a
        >.
      </p>
    </section>

    <section>
      <h2>Modifications</h2>
      <p>
        Cette politique peut évoluer, par exemple lors de l’ajout d’une nouvelle fonctionnalité. La
        date de dernière mise à jour figure en haut de cette page. En cas de changement important,
        vous en serez informé par e-mail ou lors de votre prochaine connexion.
      </p>
    </section>
  </LegalPage>
</template>
