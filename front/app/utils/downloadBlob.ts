// Saves a file received from the API, which a plain link could not download with the session cookie and errors handled
export function downloadBlob(blob: Blob, filename: string) {
  const url = URL.createObjectURL(blob);
  const link = document.createElement('a');
  link.href = url;
  link.download = filename;
  link.click();
  // Revoked once the browser has started the download
  setTimeout(() => URL.revokeObjectURL(url));
}
