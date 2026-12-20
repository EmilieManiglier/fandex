// Version of the terms of use in effect, published as a PDF document
export type Term = {
  readonly id: number;
  readonly version: number;
  readonly effective_at: string;
  readonly document_url: string;
  readonly has_accepted_last_version: boolean;
};
