import type { InjectionKey } from 'vue';

// Works the catalogue filters apply to: the whole catalogue (null) or one list of the current user
export type CatalogueScope = { listSlug: string } | null;

const CATALOGUE_SCOPE_KEY: InjectionKey<CatalogueScope> = Symbol('catalogue-scope');

// A page shares its scope with the filters components it renders
export const provideCatalogueScope = (scope: CatalogueScope) => provide(CATALOGUE_SCOPE_KEY, scope);

export const useCatalogueScope = (): CatalogueScope => inject(CATALOGUE_SCOPE_KEY, null);
