export const ACCOUNT_DELETED_QUERY = { compte: 'supprime' } as const;

export const ROUTES = {
  home: '/',
  catalogue: '/catalogue',
  people: '/personnes',

  legalNotice: '/mentions-legales',
  privacyPolicy: '/politique-de-confidentialite',
  terms: '/conditions-generales-utilisation',
  contact: '/contact',
  installApp: '/installer-l-application',

  // Auth
  login: '/connexion',
  register: '/inscription',
  // Second step of the registration: the email is confirmed with the code sent on sign up
  registerVerification: '/inscription/verification',
  // Last step of the registration, once the email is confirmed
  registerContent: '/inscription/contenus',
  forgotPassword: '/mot-de-passe-oublie',
  // Must match the link sent by the API in the reset password email
  resetPassword: '/nouveau-mot-de-passe',

  // Profile
  profileIndex: '/profil',
  profileFavorites: '/profil/mes-favoris',
  profileLists: '/profil/mes-listes',
  profileStatistics: '/profil/mes-statistiques',
  profilePreferences: '/profil/mes-preferences',
  profileSecurity: '/profil/securite-et-donnees',

  // Admin
  adminDashboard: '/admin',
  adminWorks: '/admin/works',
  adminWorksNew: '/admin/works/new',
  adminFranchises: '/admin/franchises',
  adminFranchisesNew: '/admin/franchises/new'
};
