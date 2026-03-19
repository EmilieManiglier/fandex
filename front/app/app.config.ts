export default defineAppConfig({
  ui: {
    icons: {
      // Global loading icon for all components that support it
      loading: 'mingcute:loading-3-fill'
    },
    avatar: {
      slots: {
        root: 'app-avatar',
        fallback: 'app-avatar'
      }
    },
    dropdownMenu: {
      slots: {
        content: 'dropdown-menu-content',
        separator: 'dropdown-separator'
      }
    },
    input: {
      slots: {
        base: 'app-input'
      }
    },
    selectMenu: {
      slots: {
        base: 'select-menu',
        placeholder: 'select-menu-placeholder',
        input: 'select-menu-input',
        leadingIcon: 'select-menu-leading-icon',
        trailingClear: 'select-menu-trailing-clear'
      }
    },
    select: {
      slots: {
        base: 'select-menu',
        placeholder: 'select-menu-placeholder',
        input: 'select-menu-input',
        leadingIcon: 'select-menu-leading-icon',
        trailing: 'select-trailing'
      }
    }
  }
});
