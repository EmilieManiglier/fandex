const { execSync } = require('child_process');

const activeAdminPath = execSync('bundle show activeadmin', { encoding: 'utf-8' }).trim();
const pluginModule = require(`${activeAdminPath}/plugin.js`);
const activeAdminPlugin = pluginModule && pluginModule.default ? pluginModule.default : pluginModule;

module.exports = {
  content: [
    `${activeAdminPath}/vendor/javascript/flowbite.js`,
    `${activeAdminPath}/plugin.js`,
    `${activeAdminPath}/app/views/**/*.{arb,erb,html,rb}`,
    './app/admin/**/*.{arb,erb,html,rb}',
    './app/views/active_admin/**/*.{arb,erb,html,rb}',
    './app/views/admin/**/*.{arb,erb,html,rb}',
    './app/views/layouts/active_admin*.{erb,html}',
    './app/javascript/**/*.js'
  ],
  darkMode: 'selector',
  plugins: [activeAdminPlugin]
};
