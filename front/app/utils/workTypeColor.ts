import { workTypes, type WorkType } from '~/types/work';

export function workTypeColor(workType: WorkType): 'primary' | 'secondary' | 'warning' | 'purple' {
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

export function workTypeClasses(workType: WorkType): string {
  switch (workType) {
    case workTypes.MOVIE:
      return 'bg-primary/20 text-primary border-primary/20';
    case workTypes.SERIE:
      return 'bg-secondary/20 text-secondary border-secondary/20';
    case workTypes.ANIME:
      return 'bg-warning/20 text-warning border-warning/20';
    case workTypes.MANGA:
      return 'bg-purple/20 text-purple border-purple/20';
    default:
      return 'bg-primary/20 text-primary border-primary/20';
  }
}
