<script>
  export let show = false;
  export let title = '';
  export let onClose = () => {};
</script>
{#if show}
  <div class="ov" on:click={(e) => { if (e.target === e.currentTarget) onClose(); }}>
    <div class="modal">
      <div class="mh"><h3>{title}</h3><button class="cb" on:click={onClose}>✕</button></div>
      <div class="mb"><slot /></div>
    </div>
  </div>
{/if}
<style>
  .ov{position:fixed;inset:0;background:rgba(0,0,0,.6);backdrop-filter:blur(4px);display:flex;align-items:center;justify-content:center;z-index:1000;animation:fi .15s ease}
  .modal{background:var(--surface);border:1px solid var(--border);border-radius:var(--radius-lg);width:90%;max-width:520px;max-height:85vh;overflow-y:auto;box-shadow:0 20px 60px rgba(0,0,0,.5)}
  .mh{display:flex;justify-content:space-between;align-items:center;padding:18px 22px;border-bottom:1px solid var(--border)}
  .mh h3{font-size:16px;font-weight:600}
  .cb{width:28px;height:28px;border-radius:6px;background:var(--surface2);color:var(--text2);font-size:13px;display:flex;align-items:center;justify-content:center}
  .cb:hover{background:var(--red-bg);color:var(--red)}
  .mb{padding:22px}
  @keyframes fi{from{opacity:0}to{opacity:1}}
</style>
