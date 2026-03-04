<script>
  import { onMount } from 'svelte';
  import Modal from '../components/Modal.svelte';
  import { toast } from '../lib/store.js';
  import * as api from '../lib/api.js';

  let orders = [], loading = true, filter = 'all', searchTerm = '';
  let showDetail = false, selectedOrder = null;
  const allStatuses = ['pending','confirmed','preparing','ready for pickup','in delivery','delivered','cancelled'];
  const filterOptions = ['all', ...allStatuses];

  onMount(loadOrders);
  async function loadOrders() {
    loading = true;
    try { orders = await api.getOrders(); } catch(e){ toast(e.message,'error'); }
    finally { loading = false; }
  }

  $: filteredOrders = orders.filter(o => {
    if (filter !== 'all' && o.status !== filter) return false;
    if (searchTerm) { const s = searchTerm.toLowerCase(); return String(o.id).includes(s)||(o.restaurant?.name||'').toLowerCase().includes(s)||o.delivery_address?.toLowerCase().includes(s); }
    return true;
  });
  $: totals = { amount: filteredOrders.reduce((a,o) => a+(o.total_amount||0),0), delivery: filteredOrders.reduce((a,o) => a+(o.delivery_fee||0),0), payout: filteredOrders.reduce((a,o) => a+(o.restaurant_payout||0),0) };
  $: totals.gain = totals.payout * 0.10;

  function sc(s){ return {pending:'yellow',confirmed:'blue',preparing:'blue','ready for pickup':'purple','in delivery':'accent',delivered:'green',cancelled:'red'}[s]||'text2'; }

  function openDetail(o){ selectedOrder = o; showDetail = true; }
  async function changeStatus(oid, ns) {
    try { await api.updateOrderStatus(oid, ns); toast(`Order #${oid} → ${ns}`); await loadOrders();
      if (selectedOrder?.id === oid) selectedOrder = {...selectedOrder, status: ns};
    } catch(e){ toast(e.message,'error'); }
  }
</script>

<div class="page">
  <div class="page-header"><div><h1>Orders</h1><p class="sub">{filteredOrders.length} order{filteredOrders.length!==1?'s':''} shown</p></div>
    <button class="br" on:click={loadOrders}>↻ Refresh</button></div>

  <div class="tb">
    <div class="ti"><span class="tl">Total Amount</span><span class="tv">${totals.amount.toFixed(2)}</span></div>
    <div class="ti"><span class="tl">Delivery Fees</span><span class="tv">${totals.delivery.toFixed(2)}</span></div>
    <div class="ti"><span class="tl">Restaurant Payout</span><span class="tv">${totals.payout.toFixed(2)}</span></div>
    <div class="ti hl"><span class="tl">Your 10% Gain</span><span class="tv">${totals.gain.toFixed(2)}</span></div>
  </div>

  <div class="fl">
    <div class="ft">{#each filterOptions as f}<button class="fb" class:active={filter===f} on:click={()=>filter=f}>{f==='all'?'All':f}</button>{/each}</div>
    <input type="text" class="si" placeholder="Search ID, restaurant, address..." bind:value={searchTerm} />
  </div>

  {#if loading}<div class="ld">Loading...</div>
  {:else}
    <div class="tw"><table>
      <thead><tr><th>ID</th><th>Restaurant</th><th>Status</th><th>Items</th><th>Total</th><th>Delivery</th><th>Payout</th><th>Date</th><th>Actions</th></tr></thead>
      <tbody>{#each filteredOrders as o (o.id)}
        <tr class="ck" on:click={()=>openDetail(o)}>
          <td class="mono">#{o.id}</td><td>{o.restaurant?.name||`#${o.restaurant_id}`}</td>
          <td><span class="badge" style="--c:var(--{sc(o.status)});--cbg:var(--{sc(o.status)}-bg)">{o.status}</span></td>
          <td class="mono">{o.items?.length||0}</td><td class="mono">${o.total_amount?.toFixed(2)}</td>
          <td class="mono">${o.delivery_fee?.toFixed(2)}</td><td class="mono">${o.restaurant_payout?.toFixed(2)}</td>
          <td class="tm">{o.created_at?.split('T')[0]||'—'}</td>
          <td><select class="ss" value={o.status} on:click|stopPropagation on:change={e=>changeStatus(o.id,e.target.value)}>
            {#each allStatuses as s}<option value={s} selected={s===o.status}>{s}</option>{/each}
          </select></td>
        </tr>
      {/each}</tbody>
    </table>
    {#if filteredOrders.length===0}<div class="em">No orders match your filter</div>{/if}
    </div>
  {/if}
</div>

<Modal show={showDetail} title="Order #{selectedOrder?.id}" onClose={()=>showDetail=false}>
  {#if selectedOrder}
    <div class="det">
      <div class="dr"><span class="dl">Status</span><span class="badge" style="--c:var(--{sc(selectedOrder.status)});--cbg:var(--{sc(selectedOrder.status)}-bg)">{selectedOrder.status}</span></div>
      <div class="dr"><span class="dl">Restaurant</span><span>{selectedOrder.restaurant?.name||`#${selectedOrder.restaurant_id}`}</span></div>
      <div class="dr"><span class="dl">Total</span><span class="mono">${selectedOrder.total_amount?.toFixed(2)}</span></div>
      <div class="dr"><span class="dl">Delivery Fee</span><span class="mono">${selectedOrder.delivery_fee?.toFixed(2)}</span></div>
      <div class="dr"><span class="dl">Restaurant Payout</span><span class="mono">${selectedOrder.restaurant_payout?.toFixed(2)}</span></div>
      <div class="dr"><span class="dl">Your 10% Gain</span><span class="mono ac">${(selectedOrder.restaurant_payout*0.10).toFixed(2)}</span></div>
      <div class="dr"><span class="dl">Address</span><span class="sm">{selectedOrder.delivery_address||'—'}</span></div>
      {#if selectedOrder.notes}<div class="dr"><span class="dl">Notes</span><span class="sm">{selectedOrder.notes}</span></div>{/if}
      <div class="dr"><span class="dl">Date</span><span class="sm">{selectedOrder.created_at||'—'}</span></div>

      {#if selectedOrder.items?.length > 0}
        <div class="ds">Order Items</div>
        {#each selectedOrder.items as it}
          <div class="di">
            {#if it.image_url}<img src={it.image_url} alt="" class="dii" />{/if}
            <span>{it.quantity}× {it.name}</span>
            <span class="mono">${(it.price*it.quantity).toFixed(2)}</span>
          </div>
        {/each}
      {/if}

      <div class="ds">Change Status</div>
      <div class="sbs">{#each allStatuses as s}
        <button class="sb" class:active={selectedOrder.status===s} on:click={()=>changeStatus(selectedOrder.id,s)}>{s}</button>
      {/each}</div>
    </div>
  {/if}
</Modal>

<style>
  .page{padding:28px 32px}.page-header{display:flex;justify-content:space-between;align-items:flex-start;margin-bottom:20px}
  .page-header h1{font-size:24px;font-weight:700;letter-spacing:-.5px}.sub{color:var(--text3);font-size:14px;margin-top:4px}
  .ld{color:var(--text3);padding:40px;text-align:center}
  .br{background:var(--surface2);color:var(--text2);padding:8px 16px;border-radius:var(--radius-sm);font-size:13px;font-weight:600;transition:all .15s}.br:hover{background:var(--surface3);color:var(--text)}
  .tb{display:grid;grid-template-columns:repeat(auto-fill,minmax(180px,1fr));gap:10px;margin-bottom:20px}
  .ti{background:var(--surface);border:1px solid var(--border);border-radius:var(--radius-sm);padding:12px 14px;display:flex;flex-direction:column;gap:4px}
  .ti.hl{border-color:var(--accent-dim);background:var(--accent-bg)}.tl{font-size:11px;color:var(--text3);font-weight:500}.tv{font-family:var(--mono);font-size:18px;font-weight:700}
  .fl{display:flex;gap:12px;margin-bottom:16px;flex-wrap:wrap;align-items:center}
  .ft{display:flex;gap:4px;flex-wrap:wrap}
  .fb{padding:6px 12px;border-radius:16px;font-size:12px;font-weight:500;background:var(--surface2);color:var(--text3);text-transform:capitalize;transition:all .15s}
  .fb:hover{color:var(--text);background:var(--surface3)}.fb.active{background:var(--accent-bg);color:var(--accent)}
  .si{padding:8px 14px;background:var(--surface);border:1px solid var(--border);border-radius:var(--radius-sm);color:var(--text);font-size:13px;width:260px;transition:border-color .15s}.si:focus{border-color:var(--accent)}
  .tw{background:var(--surface);border:1px solid var(--border);border-radius:var(--radius);overflow:hidden}
  table{width:100%;border-collapse:collapse}
  th{text-align:left;padding:10px 14px;font-size:11px;font-weight:600;color:var(--text3);text-transform:uppercase;letter-spacing:.5px;background:var(--surface2);border-bottom:1px solid var(--border)}
  td{padding:10px 14px;font-size:13px;border-bottom:1px solid var(--border)}tr:last-child td{border-bottom:none}
  tr.ck{cursor:pointer}tr.ck:hover td{background:var(--surface2)}
  .mono{font-family:var(--mono);font-size:12px}.tm{color:var(--text3);font-size:12px}
  .badge{display:inline-block;padding:3px 10px;border-radius:12px;font-size:11px;font-weight:600;background:var(--cbg,var(--surface2));color:var(--c,var(--text2));text-transform:capitalize}
  .ss{padding:4px 8px;background:var(--surface2);border:1px solid var(--border);border-radius:4px;color:var(--text);font-size:11px;cursor:pointer;text-transform:capitalize}
  .em{padding:30px;text-align:center;color:var(--text3);font-size:13px}
  .det{display:flex;flex-direction:column;gap:10px}
  .dr{display:flex;justify-content:space-between;align-items:center;padding:6px 0;border-bottom:1px solid var(--border)}
  .dl{font-size:13px;color:var(--text3);font-weight:500}.sm{font-size:13px;max-width:250px;text-align:right}.ac{color:var(--accent)}
  .ds{font-size:12px;font-weight:600;color:var(--text3);text-transform:uppercase;letter-spacing:.5px;margin-top:10px;padding-top:10px;border-top:1px solid var(--border)}
  .di{display:flex;justify-content:space-between;align-items:center;font-size:13px;padding:4px 0;gap:8px}
  .dii{width:32px;height:32px;border-radius:4px;object-fit:cover}
  .sbs{display:flex;flex-wrap:wrap;gap:6px;margin-top:6px}
  .sb{padding:6px 12px;border-radius:var(--radius-sm);font-size:12px;font-weight:500;background:var(--surface2);color:var(--text3);text-transform:capitalize;transition:all .15s}
  .sb:hover{background:var(--surface3);color:var(--text)}.sb.active{background:var(--accent);color:#fff}
</style>
