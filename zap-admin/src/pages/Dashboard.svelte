<script>
  import { onMount } from 'svelte';
  import { getStats, getOrders } from '../lib/api.js';
  import { toast } from '../lib/store.js';
  let stats = null, recentOrders = [], loading = true;
  onMount(async () => {
    try {
      const [s, orders] = await Promise.all([getStats(), getOrders()]);
      stats = s; recentOrders = orders.slice(0, 8);
    } catch (e) { toast(e.message, 'error'); }
    finally { loading = false; }
  });
  function sc(s) {
    return {pending:'yellow',confirmed:'blue',preparing:'blue','ready for pickup':'purple','in delivery':'accent',delivered:'green',cancelled:'red'}[s]||'text2';
  }
</script>

<div class="page">
  <div class="ph"><h1>Dashboard</h1><p class="sub">Overview of your Zap Delivery platform</p></div>
  {#if loading}<div class="ld">Loading...</div>
  {:else if stats}
    <div class="sg">
      <div class="sc"><div class="si" style="background:var(--accent-bg);color:var(--accent)">📦</div><div><div class="sv">{stats.total_orders}</div><div class="sl">Total Orders</div></div></div>
      <div class="sc"><div class="si" style="background:var(--green-bg);color:var(--green)">💰</div><div><div class="sv">${stats.total_amount}</div><div class="sl">Total Revenue</div></div></div>
      <div class="sc"><div class="si" style="background:var(--blue-bg);color:var(--blue)">🚚</div><div><div class="sv">${stats.total_delivery_fee}</div><div class="sl">Delivery Fees</div></div></div>
      <div class="sc"><div class="si" style="background:var(--purple-bg);color:var(--purple)">🏪</div><div><div class="sv">${stats.total_restaurant_payout}</div><div class="sl">Restaurant Payouts</div></div></div>
      <div class="sc hl"><div class="si" style="background:var(--accent-bg);color:var(--accent)">⚡</div><div><div class="sv">${stats.platform_gain_10pct}</div><div class="sl">Platform Gain (10%)</div></div></div>
      <div class="sc"><div class="si" style="background:var(--green-bg);color:var(--green)">🏬</div><div><div class="sv">{stats.total_restaurants}</div><div class="sl">Restaurants</div></div></div>
    </div>
    {#if stats.status_counts && Object.keys(stats.status_counts).length > 0}
      <div class="st">Order Status Breakdown</div>
      <div class="sgs">{#each Object.entries(stats.status_counts) as [status, count]}
        <div class="sch" style="--c:var(--{sc(status)});--cbg:var(--{sc(status)}-bg)"><span class="sd"></span><span class="sn">{status}</span><span class="sct">{count}</span></div>
      {/each}</div>
    {/if}
    {#if recentOrders.length > 0}
      <div class="st">Recent Orders</div>
      <div class="tw"><table>
        <thead><tr><th>ID</th><th>Restaurant</th><th>Status</th><th>Total</th><th>Delivery</th><th>Date</th></tr></thead>
        <tbody>{#each recentOrders as o}
          <tr><td class="mono">#{o.id}</td><td>{o.restaurant?.name||`#${o.restaurant_id}`}</td>
          <td><span class="badge" style="--c:var(--{sc(o.status)});--cbg:var(--{sc(o.status)}-bg)">{o.status}</span></td>
          <td class="mono">${o.total_amount?.toFixed(2)}</td><td class="mono">${o.delivery_fee?.toFixed(2)}</td>
          <td class="tm">{o.created_at?.split('T')[0]||'—'}</td></tr>
        {/each}</tbody>
      </table></div>
    {/if}
  {/if}
</div>

<style>
  .page{padding:28px 32px}.ph{margin-bottom:28px}.ph h1{font-size:24px;font-weight:700;letter-spacing:-.5px}.sub{color:var(--text3);font-size:14px;margin-top:4px}.ld{color:var(--text3);padding:40px;text-align:center}
  .sg{display:grid;grid-template-columns:repeat(auto-fill,minmax(220px,1fr));gap:14px;margin-bottom:32px}
  .sc{background:var(--surface);border:1px solid var(--border);border-radius:var(--radius);padding:18px;display:flex;align-items:center;gap:14px;transition:border-color .15s}
  .sc:hover{border-color:var(--border2)}.sc.hl{border-color:var(--accent-dim);background:linear-gradient(135deg,var(--surface),var(--accent-bg))}
  .si{width:42px;height:42px;border-radius:var(--radius-sm);display:flex;align-items:center;justify-content:center;font-size:20px;flex-shrink:0}
  .sv{font-size:20px;font-weight:700;letter-spacing:-.5px}.sl{font-size:12px;color:var(--text3);margin-top:2px}
  .st{font-size:15px;font-weight:600;margin-bottom:14px;color:var(--text2)}
  .sgs{display:flex;flex-wrap:wrap;gap:8px;margin-bottom:32px}
  .sch{display:flex;align-items:center;gap:8px;padding:8px 14px;background:var(--cbg,var(--surface2));border-radius:20px;font-size:13px}
  .sd{width:7px;height:7px;border-radius:50%;background:var(--c,var(--text3))}.sn{color:var(--c,var(--text2));font-weight:500;text-transform:capitalize}.sct{color:var(--text);font-weight:700;font-family:var(--mono);font-size:13px}
  .tw{background:var(--surface);border:1px solid var(--border);border-radius:var(--radius);overflow:hidden}
  table{width:100%;border-collapse:collapse}
  th{text-align:left;padding:12px 16px;font-size:11px;font-weight:600;color:var(--text3);text-transform:uppercase;letter-spacing:.5px;background:var(--surface2);border-bottom:1px solid var(--border)}
  td{padding:12px 16px;font-size:14px;border-bottom:1px solid var(--border)}tr:last-child td{border-bottom:none}tr:hover td{background:var(--surface2)}
  .mono{font-family:var(--mono);font-size:13px}.tm{color:var(--text3);font-size:13px}
  .badge{display:inline-block;padding:3px 10px;border-radius:12px;font-size:12px;font-weight:600;background:var(--cbg,var(--surface2));color:var(--c,var(--text2));text-transform:capitalize}
</style>
