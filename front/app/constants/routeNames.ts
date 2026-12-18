export const ROUTES = {
  home: '/',
  catalogue: '/catalogue',
  legalNotice: '/mentions-legales',
  privacyPolicy: '/politique-de-confidentialite',

  // Auth
  login: '/connexion',
  register: '/inscription',
  // Second step of the registration, once the account is created
  registerContent: '/inscription/contenus',
  forgotPassword: '/mot-de-passe-oublie',
  // Must match the link sent by the API in the reset password email
  resetPassword: '/nouveau-mot-de-passe',

  // Profile
  profileIndex: '/profil',
  profileFavorites: '/profil/mes-favoris',
  profileLists: '/profil/mes-listes',
  profileSettings: '/profil/mes-informations',

  // Admin
  adminDashboard: '/admin',
  adminWorks: '/admin/works',
  adminWorksNew: '/admin/works/new',
  adminFranchises: '/admin/franchises',
  adminFranchisesNew: '/admin/franchises/new'
};
