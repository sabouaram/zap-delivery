import { writable } from 'svelte/store';
export const currentPage = writable('dashboard');
export const isConnected = writable(false);
export const toastMessage = writable(null);
export function toast(msg, type = 'success') {
  toastMessage.set({ msg, type });
  setTimeout(() => toastMessage.set(null), 3000);
}
