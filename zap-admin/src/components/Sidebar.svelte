<script>
  import { currentPage, isConnected } from '../lib/store.js';
  const navItems = [
    { id: 'dashboard', label: 'Dashboard', icon: '⚡' },
    { id: 'restaurants', label: 'Restaurants', icon: '🏪' },
    { id: 'orders', label: 'Orders', icon: '📦' },
    { id: 'settings', label: 'Settings', icon: '⚙️' },
  ];
</script>

<aside class="sidebar">
  <div class="logo">
    <span class="logo-mark">Z</span>
    <div><div class="logo-text">Zap Admin</div><div class="logo-sub">Management Panel</div></div>
  </div>
  <div class="conn" class:ok={$isConnected}><span class="dot"></span>{$isConnected ? 'Connected' : 'Not connected'}</div>
  <nav>
    <div class="nav-label">MENU</div>
    {#each navItems as item}
      <button class="nav-item" class:active={$currentPage === item.id} on:click={() => currentPage.set(item.id)}>
        <span class="ni">{item.icon}</span><span>{item.label}</span>
      </button>
    {/each}
  </nav>
</aside>

<style>
  .sidebar{width:240px;min-height:100vh;background:var(--surface);border-right:1px solid var(--border);padding:20px 14px;position:fixed;top:0;left:0;bottom:0;z-index:100;display:flex;flex-direction:column}
  .logo{display:flex;align-items:center;gap:10px;padding:4px 8px;margin-bottom:16px}
  .logo-mark{width:36px;height:36px;background:var(--accent);border-radius:8px;display:flex;align-items:center;justify-content:center;font-weight:700;font-size:18px;color:#fff}
  .logo-text{font-weight:700;font-size:16px;letter-spacing:-0.3px}
  .logo-sub{font-size:11px;color:var(--text3)}
  .conn{display:flex;align-items:center;gap:6px;font-size:12px;color:var(--red);padding:8px 12px;background:var(--red-bg);border-radius:var(--radius-sm);margin-bottom:20px}
  .conn.ok{color:var(--green);background:var(--green-bg)}
  .dot{width:6px;height:6px;border-radius:50%;background:currentColor}
  .nav-label{font-size:10px;font-weight:600;color:var(--text3);letter-spacing:1.5px;padding:0 8px;margin-bottom:6px}
  nav{display:flex;flex-direction:column;gap:2px}
  .nav-item{display:flex;align-items:center;gap:10px;padding:10px 12px;border-radius:var(--radius-sm);background:transparent;color:var(--text2);font-size:14px;font-weight:500;transition:all .15s;width:100%;text-align:left}
  .nav-item:hover{background:var(--surface2);color:var(--text)}
  .nav-item.active{background:var(--accent-bg);color:var(--accent)}
  .ni{font-size:16px;width:20px;text-align:center}
</style>
