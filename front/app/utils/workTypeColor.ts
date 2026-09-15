import { workTypes } from '~/types/work';

export function workTypeColor(workType: string): 'primary' | 'secondary' | 'warning' | 'purple' {
  switch (workType) {
    case workTypes.MOVIE:
      return 'primary';
    case workTypes.SERIE:
      return 'secondary';
    case workTypes.ANIME:
      return 'warning';
    case workTypes.MANGA:
      return 'purple';
    default:
      return 'primary';
  }
}
