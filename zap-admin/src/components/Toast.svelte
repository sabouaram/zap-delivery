<script>
  import { toastMessage } from '../lib/store.js';
</script>
{#if $toastMessage}
  <div class="toast" class:error={$toastMessage.type === 'error'}>{$toastMessage.msg}</div>
{/if}
<style>
  .toast{position:fixed;top:20px;right:20px;background:var(--green);color:#fff;padding:12px 20px;border-radius:var(--radius);font-size:14px;font-weight:500;z-index:9999;animation:si .2s ease;box-shadow:0 4px 20px rgba(0,0,0,.4)}
  .toast.error{background:var(--red)}
  @keyframes si{from{transform:translateX(100px);opacity:0}to{transform:translateX(0);opacity:1}}
</style>
