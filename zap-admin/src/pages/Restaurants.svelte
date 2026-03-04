<script>
  import { onMount } from 'svelte';
  import Modal from '../components/Modal.svelte';
  import { toast } from '../lib/store.js';
  import * as api from '../lib/api.js';

  let restaurants = [], loading = true, expandedId = null;

  let showRestModal = false, editingRest = null;
  let restForm = { name:'', address:'', phone_number:'', type:'restaurant', latitude:0, longitude:0, is_open:true, owner_id:1 };
  let restFile = null;       
  let restPreview = '';    

  let showCatModal = false, catRestId = null, catName = '';

  let showItemModal = false, editingItem = null, itemCatId = null;
  let itemForm = { name:'', description:'', price:0, available:true };
  let itemFile = null;
  let itemPreview = '';

  const shopTypes = ['grocery','pharmacy','restaurant','tobacco','drinks','bakery','butchery'];

  onMount(loadRestaurants);

  async function loadRestaurants() {
    loading = true;
    try { restaurants = await api.getRestaurants(); }
    catch (e) { toast(e.message, 'error'); }
    finally { loading = false; }
  }

  function toggleExpand(id) { expandedId = expandedId === id ? null : id; }

  function onRestFileChange(e) {
    restFile = e.target.files[0] || null;
    restPreview = restFile ? URL.createObjectURL(restFile) : '';
  }
  function onItemFileChange(e) {
    itemFile = e.target.files[0] || null;
    itemPreview = itemFile ? URL.createObjectURL(itemFile) : '';
  }

  function openNewRestaurant() {
    editingRest = null;
    restForm = { name:'', address:'', phone_number:'', type:'restaurant', latitude:0, longitude:0, is_open:true, owner_id:1 };
    restFile = null; restPreview = '';
    showRestModal = true;
  }
  function openEditRestaurant(r) {
    editingRest = r;
    restForm = { name:r.name, address:r.address, phone_number:r.phone_number, type:r.type, latitude:r.latitude, longitude:r.longitude, is_open:r.open, owner_id:r.owner_id };
    restFile = null; restPreview = r.logo_url || '';
    showRestModal = true;
  }
  async function saveRestaurant() {
    try {
      if (editingRest) {
        await api.updateRestaurant(editingRest.id, restForm, restFile);
        toast('Restaurant updated');
      } else {
        if (!restFile) { toast('Logo image is required', 'error'); return; }
        await api.createRestaurant(restForm, restFile);
        toast('Restaurant created');
      }
      showRestModal = false;
      await loadRestaurants();
    } catch (e) { toast(e.message, 'error'); }
  }
  async function removeRestaurant(id) {
    if (!confirm('Delete this restaurant and all its data?')) return;
    try { await api.deleteRestaurant(id); toast('Restaurant deleted'); await loadRestaurants(); }
    catch (e) { toast(e.message, 'error'); }
  }

  function openNewCategory(restId) { catRestId = restId; catName = ''; showCatModal = true; }
  async function saveCategory() {
    try { await api.createCategory(catRestId, { name: catName }); toast('Category created'); showCatModal = false; await loadRestaurants(); }
    catch (e) { toast(e.message, 'error'); }
  }
  async function removeCategory(id) {
    if (!confirm('Delete this category and all its items?')) return;
    try { await api.deleteCategory(id); toast('Category deleted'); await loadRestaurants(); }
    catch (e) { toast(e.message, 'error'); }
  }

  function openNewItem(catId) {
    editingItem = null; itemCatId = catId;
    itemForm = { name:'', description:'', price:0, available:true };
    itemFile = null; itemPreview = '';
    showItemModal = true;
  }
  function openEditItem(item) {
    editingItem = item; itemCatId = item.category_id;
    itemForm = { name:item.name, description:item.description, price:item.price, available:item.available };
    itemFile = null; itemPreview = item.image_url || '';
    showItemModal = true;
  }
  async function saveItem() {
    try {
      if (editingItem) {
        await api.updateItem(editingItem.id, itemForm, itemFile);
        toast('Item updated');
      } else {
        if (!itemFile) { toast('Item image is required', 'error'); return; }
        await api.createItem(itemCatId, itemForm, itemFile);
        toast('Item created');
      }
      showItemModal = false;
      await loadRestaurants();
    } catch (e) { toast(e.message, 'error'); }
  }
  async function removeItem(id) {
    if (!confirm('Delete this item?')) return;
    try { await api.deleteItem(id); toast('Item deleted'); await loadRestaurants(); }
    catch (e) { toast(e.message, 'error'); }
  }
</script>

<div class="page">
  <div class="page-header">
    <div><h1>Restaurants</h1><p class="sub">{restaurants.length} restaurant{restaurants.length !== 1 ? 's' : ''}</p></div>
    <button class="btn-primary" on:click={openNewRestaurant}>+ New Restaurant</button>
  </div>

  {#if loading}<div class="ld">Loading...</div>
  {:else}
    <div class="rest-list">
      {#each restaurants as r (r.id)}
        <div class="rc" class:expanded={expandedId === r.id}>
          <div class="rh" role="button" tabindex="0" on:click={() => toggleExpand(r.id)} on:keydown={(e) => e.key === 'Enter' && toggleExpand(r.id)}>
            <div class="ri">
              {#if r.logo_url}<img src={r.logo_url} alt="" class="rl" />{:else}<div class="rlp">🏪</div>{/if}
              <div>
                <div class="rn">{r.name}</div>
                <div class="rm">
                  <span class="bs" class:open={r.open}>{r.open ? 'Open' : 'Closed'}</span>
                  <span class="rt">{r.type||'—'}</span>
                  <span class="ra">{r.address}</span>
                </div>
              </div>
            </div>
            <div class="ras">
              <button class="bi" on:click|stopPropagation={() => openEditRestaurant(r)} title="Edit">✏️</button>
              <button class="bi danger" on:click|stopPropagation={() => removeRestaurant(r.id)} title="Delete">🗑️</button>
              <span class="chv" class:rot={expandedId === r.id}>▾</span>
            </div>
          </div>

          {#if expandedId === r.id}
            <div class="rb">
              <div class="ch"><span class="ct">Categories & Menu Items</span><button class="btn-sm" on:click={() => openNewCategory(r.id)}>+ Category</button></div>
              {#if r.categories && r.categories.length > 0}
                {#each r.categories as cat (cat.id)}
                  <div class="cb">
                    <div class="cbh">
                      <span class="cn">📂 {cat.name}</span>
                      <div class="ca">
                        <button class="bx" on:click={() => openNewItem(cat.id)}>+ Item</button>
                        <button class="bx danger" on:click={() => removeCategory(cat.id)}>Delete</button>
                      </div>
                    </div>
                    {#if cat.items && cat.items.length > 0}
                      <div class="ig">
                        {#each cat.items as item (item.id)}
                          <div class="ic">
                            {#if item.image_url}<img src={item.image_url} alt="" class="ii" />{/if}
                            <div class="iinf">
                              <div class="iname">{item.name}</div>
                              <div class="idesc">{item.description||'—'}</div>
                              <div class="ibot">
                                <span class="iprice">${item.price?.toFixed(2)}</span>
                                <span class="iav" class:avail={item.available}>{item.available?'Available':'Unavailable'}</span>
                              </div>
                            </div>
                            <div class="iacts">
                              <button class="bx" on:click={() => openEditItem(item)}>Edit</button>
                              <button class="bx danger" on:click={() => removeItem(item.id)}>Del</button>
                            </div>
                          </div>
                        {/each}
                      </div>
                    {:else}<div class="em">No items yet</div>{/if}
                  </div>
                {/each}
              {:else}<div class="em">No categories — add one to start building the menu</div>{/if}
            </div>
          {/if}
        </div>
      {/each}
    </div>
    {#if restaurants.length === 0}
      <div class="es"><div style="font-size:48px;margin-bottom:12px">🏪</div><p>No restaurants yet</p><button class="btn-primary" on:click={openNewRestaurant}>Create First Restaurant</button></div>
    {/if}
  {/if}
</div>

<!-- Restaurant Modal -->
<Modal show={showRestModal} title={editingRest ? 'Edit Restaurant' : 'New Restaurant'} onClose={() => showRestModal = false}>
  <div class="form">
    <label>Name <input type="text" bind:value={restForm.name} placeholder="Restaurant name" /></label>
    <label>Address <input type="text" bind:value={restForm.address} placeholder="Full address" /></label>
    <label>Phone <input type="text" bind:value={restForm.phone_number} placeholder="+961..." /></label>
    <label>Type <select bind:value={restForm.type}>{#each shopTypes as t}<option value={t}>{t}</option>{/each}</select></label>
    <div class="form-row">
      <label>Latitude <input type="number" step="any" bind:value={restForm.latitude} /></label>
      <label>Longitude <input type="number" step="any" bind:value={restForm.longitude} /></label>
    </div>
    <label>Owner ID <input type="number" bind:value={restForm.owner_id} /></label>
    <label class="cbl"><input type="checkbox" bind:checked={restForm.is_open} /><span>Open</span></label>

    <!-- File upload for logo -->
    <label>Logo Image {#if editingRest}<span class="hint">(leave empty to keep current)</span>{/if}
      <input type="file" accept="image/*" on:change={onRestFileChange} />
    </label>
    {#if restPreview}
      <div class="preview"><img src={restPreview} alt="preview" /></div>
    {/if}

    <button class="btn-primary full" on:click={saveRestaurant}>{editingRest ? 'Update' : 'Create'} Restaurant</button>
  </div>
</Modal>

<!-- Category Modal -->
<Modal show={showCatModal} title="New Category" onClose={() => showCatModal = false}>
  <div class="form">
    <label>Category Name <input type="text" bind:value={catName} placeholder="e.g. Burgers, Drinks..." /></label>
    <button class="btn-primary full" on:click={saveCategory}>Create Category</button>
  </div>
</Modal>

<!-- Item Modal -->
<Modal show={showItemModal} title={editingItem ? 'Edit Item' : 'New Item'} onClose={() => showItemModal = false}>
  <div class="form">
    <label>Name <input type="text" bind:value={itemForm.name} placeholder="Item name" /></label>
    <label>Description <input type="text" bind:value={itemForm.description} placeholder="Short description" /></label>
    <label>Price <input type="number" step="0.01" bind:value={itemForm.price} /></label>
    <label class="cbl"><input type="checkbox" bind:checked={itemForm.available} /><span>Available</span></label>

    <!-- File upload for item image -->
    <label>Item Image {#if editingItem}<span class="hint">(leave empty to keep current)</span>{/if}
      <input type="file" accept="image/*" on:change={onItemFileChange} />
    </label>
    {#if itemPreview}
      <div class="preview"><img src={itemPreview} alt="preview" /></div>
    {/if}

    <button class="btn-primary full" on:click={saveItem}>{editingItem ? 'Update' : 'Create'} Item</button>
  </div>
</Modal>

<style>
  .page{padding:28px 32px}.page-header{display:flex;justify-content:space-between;align-items:flex-start;margin-bottom:24px}
  .page-header h1{font-size:24px;font-weight:700;letter-spacing:-.5px}.sub{color:var(--text3);font-size:14px;margin-top:4px}
  .ld{color:var(--text3);padding:40px;text-align:center}
  .rest-list{display:flex;flex-direction:column;gap:10px}
  .rc{background:var(--surface);border:1px solid var(--border);border-radius:var(--radius);overflow:hidden;transition:border-color .15s}
  .rc:hover{border-color:var(--border2)}.rc.expanded{border-color:var(--accent-dim)}
  .rh{display:flex;justify-content:space-between;align-items:center;padding:14px 18px;cursor:pointer;transition:background .1s}
  .rh:hover{background:var(--surface2)}.ri{display:flex;align-items:center;gap:12px}
  .rl{width:40px;height:40px;border-radius:8px;object-fit:cover}
  .rlp{width:40px;height:40px;border-radius:8px;background:var(--surface3);display:flex;align-items:center;justify-content:center;font-size:20px}
  .rn{font-size:15px;font-weight:600}.rm{display:flex;gap:8px;align-items:center;margin-top:3px;font-size:12px;color:var(--text3)}
  .bs{padding:2px 8px;border-radius:10px;font-size:11px;font-weight:600;background:var(--red-bg);color:var(--red)}
  .bs.open{background:var(--green-bg);color:var(--green)}.rt{text-transform:capitalize}
  .ra{max-width:200px;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}
  .ras{display:flex;align-items:center;gap:6px}
  .chv{color:var(--text3);font-size:18px;transition:transform .2s;margin-left:6px}.chv.rot{transform:rotate(180deg)}
  .rb{border-top:1px solid var(--border);padding:18px;background:var(--bg)}
  .ch{display:flex;justify-content:space-between;align-items:center;margin-bottom:14px}
  .ct{font-size:13px;font-weight:600;color:var(--text2);text-transform:uppercase;letter-spacing:.5px}
  .cb{background:var(--surface);border:1px solid var(--border);border-radius:var(--radius-sm);margin-bottom:10px;overflow:hidden}
  .cbh{display:flex;justify-content:space-between;align-items:center;padding:10px 14px;background:var(--surface2);border-bottom:1px solid var(--border)}
  .cn{font-size:14px;font-weight:600}.ca{display:flex;gap:6px}
  .ig{display:grid;grid-template-columns:repeat(auto-fill,minmax(280px,1fr));gap:8px;padding:10px}
  .ic{display:flex;gap:10px;padding:10px;border:1px solid var(--border);border-radius:var(--radius-sm);background:var(--surface);align-items:flex-start}
  .ii{width:50px;height:50px;border-radius:6px;object-fit:cover;flex-shrink:0}
  .iinf{flex:1;min-width:0}.iname{font-size:14px;font-weight:600}
  .idesc{font-size:12px;color:var(--text3);margin-top:2px;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}
  .ibot{display:flex;gap:8px;align-items:center;margin-top:6px}
  .iprice{font-family:var(--mono);font-size:14px;font-weight:600;color:var(--green)}
  .iav{font-size:11px;color:var(--red)}.iav.avail{color:var(--green)}
  .iacts{display:flex;flex-direction:column;gap:4px;flex-shrink:0}
  .em{padding:16px;text-align:center;color:var(--text3);font-size:13px}
  .es{text-align:center;padding:60px 20px;color:var(--text3)}
  .es p{margin-bottom:16px}

  .btn-primary{background:var(--accent);color:#fff;padding:10px 18px;border-radius:var(--radius-sm);font-size:14px;font-weight:600;transition:opacity .15s}
  .btn-primary:hover{opacity:.85}.btn-primary.full{width:100%;margin-top:8px}
  .btn-sm{background:var(--accent-bg);color:var(--accent);padding:6px 12px;border-radius:var(--radius-sm);font-size:12px;font-weight:600;transition:opacity .15s}
  .btn-sm:hover{opacity:.8}
  .bx{background:var(--surface3);color:var(--text2);padding:4px 10px;border-radius:4px;font-size:11px;font-weight:600;transition:all .15s}
  .bx:hover{background:var(--border);color:var(--text)}.bx.danger{color:var(--red)}.bx.danger:hover{background:var(--red-bg)}
  .bi{width:30px;height:30px;border-radius:6px;background:var(--surface2);font-size:13px;display:flex;align-items:center;justify-content:center;transition:background .15s}
  .bi:hover{background:var(--surface3)}.bi.danger:hover{background:var(--red-bg)}

  .form{display:flex;flex-direction:column;gap:14px}
  .form label{display:flex;flex-direction:column;gap:5px;font-size:13px;font-weight:500;color:var(--text2)}
  .form input[type="text"],.form input[type="number"],.form select{padding:10px 12px;background:var(--surface2);border:1px solid var(--border);border-radius:var(--radius-sm);color:var(--text);font-size:14px;transition:border-color .15s}
  .form input:focus,.form select:focus{border-color:var(--accent)}
  .form input[type="file"]{padding:8px;background:var(--surface2);border:1px dashed var(--border);border-radius:var(--radius-sm);color:var(--text2);font-size:13px;cursor:pointer}
  .form input[type="file"]:hover{border-color:var(--accent)}
  .form-row{display:grid;grid-template-columns:1fr 1fr;gap:10px}
  .cbl{flex-direction:row !important;align-items:center;gap:8px !important}
  .cbl input[type="checkbox"]{width:18px;height:18px;accent-color:var(--accent)}
  .hint{font-size:11px;color:var(--text3);font-weight:400}
  .preview{margin-top:4px}
  .preview img{width:80px;height:80px;object-fit:cover;border-radius:8px;border:1px solid var(--border)}
</style>
