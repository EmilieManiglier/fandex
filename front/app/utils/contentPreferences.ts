import { CONTENT_LANGUAGES } from '~/constants/contentPreferences';
import type { HiddenContent } from '~/types/user';
import { workTypes, type WorkType } from '~/types/work';

// A work type is fully hidden when all its language groups are hidden
export const isWorkTypeHidden = (hiddenContent: HiddenContent, workType: WorkType): boolean =>
  (hiddenContent[workType]?.length ?? 0) >= CONTENT_LANGUAGES.length;

// At least one content must stay visible, otherwise the catalogue would be empty (validated by the API too)
export const hidesEverything = (hiddenContent: HiddenContent): boolean =>
  Object.values(workTypes).every((workType) => isWorkTypeHidden(hiddenContent, workType));
